import { serve } from "https://deno.land/std@0.177.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ============= CONFIGURATION =============
// Debug environment variables
console.log('🔍 Environment secrets check:', {
  SUPABASE_URL: !!Deno.env.get('SUPABASE_URL'),
  SUPABASE_DB_URL: !!Deno.env.get('SUPABASE_DB_URL'),
  SUPABASE_SERVICE_ROLE_KEY: !!Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'),
  FIRECRAWL_API_KEY: !!Deno.env.get('FIRECRAWL_API_KEY'),
  SAM_GOV_API_KEY: !!Deno.env.get('SAM_GOV_API_KEY'),
  OPENROUTER_API_KEY: !!Deno.env.get('OPENROUTER_API_KEY'),
  GEMINI_API_KEY: !!Deno.env.get('GEMINI_API_KEY'),
  availableKeys: Object.keys(Deno.env.toObject())
})

const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || Deno.env.get('SUPABASE_DB_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  SAM_GOV_API_KEY: Deno.env.get('SAM_GOV_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
}

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'
}

// ============= SCRAPING CONFIGURATIONS =============
const SCRAPING_CONFIGS = {
  'sam-gov': {
    name: 'SAM.gov Federal',
    apiUrl: 'https://api.sam.gov/opportunities/v2/search',
    rateLimit: 100,
    batchSize: 25
  },
  'florida': {
    name: 'Florida State/Local',
    sources: [
      {
        name: "MyFloridaMarketPlace",
        searchUrl: "https://www.myfloridamarketplace.com/solicitations/search"
      },
      {
        name: "Miami-Dade County",
        searchUrl: "https://www.miamidade.gov/procurement/solicitations.asp"
      },
      {
        name: "Broward County", 
        searchUrl: "https://www.broward.org/procurement/pages/bids.aspx"
      }
    ],
    rateLimit: 10,
    batchSize: 5
  },
  'ted': {
    name: 'TED European',
    apiUrl: 'https://ted.europa.eu/api/v3/notices/search',
    rateLimit: 50,
    batchSize: 20
  }
}

// ============= UNIFIED TENDER SCHEMA =============
const TENDER_EXTRACTION_SCHEMA = {
  type: 'object',
  properties: {
    tenders: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          solicitation_number: { type: 'string', description: 'Official tender/solicitation number' },
          title: { type: 'string', description: 'Tender title' },
          description: { type: 'string', description: 'Detailed description' },
          agency: { type: 'string', description: 'Issuing agency/authority' },
          deadline: { type: 'string', description: 'Response deadline (ISO date)' },
          estimated_value: { type: 'string', description: 'Contract value estimate' },
          naics_codes: { type: 'array', items: { type: 'string' }, description: 'NAICS classification codes' },
          set_aside: { type: 'string', description: 'Set-aside type if applicable' },
          contact_email: { type: 'string', description: 'Point of contact email' },
          contact_phone: { type: 'string', description: 'Point of contact phone' },
          documents_url: { type: 'string', description: 'URL to tender documents' },
          type: { type: 'string', description: 'Tender type (RFP/RFQ/ITB/etc)' }
        },
        required: ['title']
      }
    }
  }
}

// ============= MAIN HANDLER =============
serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Parse request body with error handling
    const requestBody = await req.json().catch(() => ({}))
    const { operation, source = 'all', limit = 10, options = {} } = requestBody

    console.log(`📊 Data Pipeline - Operation: ${operation}, Source: ${source}, Limit: ${limit}`)
    console.log(`🔍 Full request body:`, requestBody)
    
    if (!operation) {
      throw new Error(`Missing required parameter: operation. Received: ${JSON.stringify(requestBody)}`)
    }

    const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)

    let result
    switch (operation) {
      case 'scrape':
        result = await handleScraping(supabase, source, limit, options)
        break
      case 'enrich':
        result = await handleEnrichment(supabase, limit, options)
        break
      case 'process':
        result = await handleProcessing(supabase, limit, options)
        break
      default:
        throw new Error(`Unknown operation: ${operation}`)
    }

    return new Response(
      JSON.stringify({ success: true, ...result }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Data Pipeline Error:', error)
    return new Response(
      JSON.stringify({ success: false, error: error.message }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 500 }
    )
  }
})

// ============= SCRAPING HANDLER =============
async function handleScraping(supabase: any, source: string, limit: number, options: any) {
  const sources = source === 'all' 
    ? Object.keys(SCRAPING_CONFIGS) 
    : [source]

  const results = {
    totalFound: 0,
    totalSaved: 0,
    sources: [] as any[]
  }

  for (const sourceType of sources) {
    console.log(`🔍 Scraping ${sourceType}...`)
    
    try {
      let sourceResult
      switch (sourceType) {
        case 'sam-gov':
          sourceResult = await scrapeSamGov(supabase, limit)
          break
        case 'florida':
          sourceResult = await scrapeFlorida(supabase, limit)
          break
        case 'ted':
          sourceResult = await scrapeTED(supabase, limit)
          break
        default:
          throw new Error(`Unknown source: ${sourceType}`)
      }

      results.totalFound += sourceResult.found || 0
      results.totalSaved += sourceResult.saved || 0
      results.sources.push({
        source: sourceType,
        ...sourceResult
      })

    } catch (error) {
      console.error(`Error scraping ${sourceType}:`, error)
      results.sources.push({
        source: sourceType,
        error: error.message,
        found: 0,
        saved: 0
      })
    }

    // Rate limit between sources
    await new Promise(resolve => setTimeout(resolve, 2000))
  }

  return results
}

// ============= SAM.GOV SCRAPER =============
async function scrapeSamGov(supabase: any, limit: number) {
  const API_KEY = CONFIG.SAM_GOV_API_KEY
  if (!API_KEY) {
    throw new Error('SAM_GOV_API_KEY not configured')
  }

  // Query SAM.gov API with correct MM/dd/yyyy date format
  const formatSamDate = (date: Date) => {
    const month = (date.getMonth() + 1).toString().padStart(2, '0')
    const day = date.getDate().toString().padStart(2, '0')
    const year = date.getFullYear()
    return `${month}/${day}/${year}`
  }
  
  const params = new URLSearchParams({
    api_key: API_KEY,
    postedFrom: formatSamDate(new Date(Date.now() - 7 * 24 * 60 * 60 * 1000)),
    postedTo: formatSamDate(new Date()),
    ptype: 'o', // opportunities only
    limit: Math.min(limit, 100).toString()
  })

  const fullUrl = `${SCRAPING_CONFIGS['sam-gov'].apiUrl}?${params}`
  console.log('🔍 SAM.gov API request:', fullUrl)
  
  const response = await fetch(fullUrl, { 
    headers: { 'Accept': 'application/json' } 
  })

  console.log('📊 SAM.gov API response:', response.status, response.statusText)
  
  if (!response.ok) {
    const errorText = await response.text().catch(() => 'Unknown error')
    console.error('❌ SAM.gov API error details:', errorText)
    throw new Error(`SAM.gov API error: ${response.status} - ${errorText}`)
  }

  const data = await response.json()
  const opportunities = data.opportunitiesData || []

  // Enrich with Firecrawl if we have URLs
  const enrichedTenders = []
  for (const opp of opportunities.slice(0, limit)) {
    try {
      let enrichedData = {
        solicitation_number: opp.solicitationNumber,
        title: opp.title,
        description: opp.description,
        agency: opp.fullParentPathName,
        deadline: opp.responseDeadLine,
        naics_codes: opp.naicsCode ? [opp.naicsCode] : [],
        set_aside: opp.typeOfSetAsideDescription,
        type: opp.type
      }

      // Try to get more details with Firecrawl
      if (opp.uiLink) {
        const firecrawlData = await scrapeWithFirecrawl(opp.uiLink)
        if (firecrawlData) {
          enrichedData = { ...enrichedData, ...firecrawlData }
        }
      }

      enrichedTenders.push(enrichedData)
    } catch (error) {
      console.error('Error enriching tender:', error)
      enrichedTenders.push({
        solicitation_number: opp.solicitationNumber,
        title: opp.title,
        description: opp.description,
        agency: opp.fullParentPathName,
        deadline: opp.responseDeadLine
      })
    }
  }

  return await batchInsertTenders(supabase, enrichedTenders, 'sam_gov')
}

// ============= FLORIDA SCRAPER =============
async function scrapeFlorida(supabase: any, limit: number) {
  const sources = SCRAPING_CONFIGS.florida.sources
  const allTenders = []
  
  for (const source of sources) {
    console.log(`📍 Scraping ${source.name}...`)
    
    try {
      // Use Firecrawl extraction for each Florida source
      const extractData = await fetch('https://api.firecrawl.dev/v2/extract', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${CONFIG.FIRECRAWL_API_KEY}`
        },
        body: JSON.stringify({
          urls: [source.searchUrl],
          schema: TENDER_EXTRACTION_SCHEMA,
          prompt: `Extract all active procurement opportunities, RFPs, RFQs, ITBs from this ${source.name} procurement page.`,
          waitFor: 5000,
          timeout: 30000
        })
      })

      if (extractData.ok) {
        const result = await extractData.json()
        if (result.success && result.data?.[0]?.tenders) {
          const tenders = result.data[0].tenders.map((t: any) => ({
            ...t,
            agency: t.agency || source.name
          }))
          allTenders.push(...tenders.slice(0, Math.ceil(limit / sources.length)))
        }
      }
    } catch (error) {
      console.error(`Error scraping ${source.name}:`, error)
    }

    // Rate limit between sources
    await new Promise(resolve => setTimeout(resolve, 3000))
  }

  return await batchInsertTenders(supabase, allTenders, 'florida_portals')
}

// ============= TED SCRAPER =============
async function scrapeTED(supabase: any, limit: number) {
  // Basic TED API implementation
  const response = await fetch(
    `${SCRAPING_CONFIGS['ted'].apiUrl}?pageSize=${limit}&sortField=ND`,
    { headers: { 'Accept': 'application/json' } }
  )

  if (!response.ok) {
    throw new Error(`TED API error: ${response.status}`)
  }

  const data = await response.json()
  const notices = data.results || []

  const tenders = notices.map((notice: any) => ({
    solicitation_number: notice.reference,
    title: notice.title,
    description: notice.description,
    agency: notice.organisation?.name,
    deadline: notice.deadline,
    naics_codes: notice.cpvs || [],
    type: notice.documentType
  }))

  return await batchInsertTenders(supabase, tenders, 'ted_european')
}

// ============= UTILITY FUNCTIONS =============
async function scrapeWithFirecrawl(url: string) {
  if (!CONFIG.FIRECRAWL_API_KEY) return null
  
  try {
    const response = await fetch('https://api.firecrawl.dev/v2/scrape', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${CONFIG.FIRECRAWL_API_KEY}`
      },
      body: JSON.stringify({
        url: url,
        formats: ['markdown'],
        onlyMainContent: true,
        timeout: 15000
      })
    })

    if (response.ok) {
      const result = await response.json()
      return {
        description: result.data?.markdown || null,
        source_url: url
      }
    }
  } catch (error) {
    console.error('Firecrawl error:', error)
  }
  
  return null
}

async function batchInsertTenders(supabase: any, tenders: any[], sourceSystem: string) {
  if (!tenders.length) {
    return { found: 0, saved: 0, tenders: [] }
  }

  try {
    // Transform tenders to match database schema
    const dbTenders = tenders.map(t => ({
      external_id: t.solicitation_number || `${sourceSystem}-${Date.now()}-${Math.random().toString(36).substring(2, 9)}`,
      title: t.title || 'Untitled Tender',
      description: t.description,
      source_url: t.documents_url || t.url,
      agency_name: t.agency, // ✅ CORRECT: database uses agency_name
      solicitation_number: t.solicitation_number,
      publication_date: new Date().toISOString(),
      deadline: t.deadline ? new Date(t.deadline).toISOString() : null,
      naics_codes: t.naics_codes || [],
      estimated_value: t.estimated_value,
      set_aside_type: t.set_aside,
      source_system: sourceSystem,
      status: 'active',
      created_at: new Date().toISOString(),
      updated_at: new Date().toISOString()
    }))

    // Batch insert with conflict handling
    const { data, error } = await supabase
      .from('tenders')
      .upsert(dbTenders, { 
        onConflict: 'external_id',
        ignoreDuplicates: false 
      })
      .select('id')

    if (error) {
      console.error('Database insert error:', error)
      throw new Error(error.message)
    }

    console.log(`✅ Successfully saved ${data?.length || 0} tenders from ${sourceSystem}`)
    
    return {
      found: tenders.length,
      saved: data?.length || 0,
      tenders: dbTenders.slice(0, 5) // Return sample for debugging
    }

  } catch (error) {
    console.error('Batch insert error:', error)
    throw error
  }
}

// ============= PLACEHOLDER HANDLERS =============
async function handleEnrichment(supabase: any, limit: number, options: any) {
  return { message: 'Enrichment not implemented yet', limit }
}

async function handleProcessing(supabase: any, limit: number, options: any) {
  return { message: 'Processing not implemented yet', limit }
}