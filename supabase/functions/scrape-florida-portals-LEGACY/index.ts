import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ============= SAFE CONFIG HEADER =============
const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
};

// Samo opozori, ne vrži napake
if (!CONFIG.SUPABASE_URL || !CONFIG.SUPABASE_SERVICE_ROLE_KEY) {
  console.warn('Missing Supabase credentials');
}

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'
};
// ============= END SAFE CONFIG =============

const FLORIDA_PROCUREMENT_SOURCES = {
  myFloridaMarketPlace: {
    name: "MyFloridaMarketPlace",
    baseUrl: "https://www.myfloridamarketplace.com",
    searchUrl: "https://www.myfloridamarketplace.com/solicitations/search",
    active: true
  },
  browardCounty: {
    name: "Broward County",
    baseUrl: "https://www.broward.org/procurement",
    searchUrl: "https://www.broward.org/procurement/pages/bids.aspx",
    active: true
  },
  miamiDade: {
    name: "Miami-Dade County",
    baseUrl: "https://www.miamidade.gov",
    searchUrl: "https://www.miamidade.gov/procurement/solicitations.asp",
    active: true
  },
  cityOfMiami: {
    name: "City of Miami",
    baseUrl: "https://www.miamigov.com",
    searchUrl: "https://www.miamigov.com/government/procurement-management/current-solicitations",
    active: true
  },
  palmBeachCounty: {
    name: "Palm Beach County",
    baseUrl: "https://discover.pbcgov.org",
    searchUrl: "https://discover.pbcgov.org/purchasing/Pages/Current-Bids.aspx",
    active: true
  }
}

const FIRECRAWL_API_KEY = CONFIG.FIRECRAWL_API_KEY
if (!FIRECRAWL_API_KEY) {
  throw new Error('Missing FIRECRAWL_API_KEY environment variable')
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Initialize Supabase client with CONFIG
    if (!CONFIG.SUPABASE_URL || !CONFIG.SUPABASE_SERVICE_ROLE_KEY) {
      throw new Error('Supabase credentials not configured')
    }
    
    const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)

    const { all_sources = true, source_name = null, limit = 10 } = await req.json()

    console.log(`🌴 Florida Portals Scraping Request - all_sources: ${all_sources}, source: ${source_name}`)

    let results: any[] = []
    let totalFound = 0
    let totalSaved = 0
    let errors: string[] = []

    // Determine which sources to scrape
    const sourcesToScrape = all_sources 
      ? Object.values(FLORIDA_PROCUREMENT_SOURCES).filter(s => s.active)
      : source_name 
        ? [FLORIDA_PROCUREMENT_SOURCES[source_name]].filter(Boolean)
        : []

    if (sourcesToScrape.length === 0) {
      return new Response(
        JSON.stringify({
          success: false,
          error: "No valid sources specified"
        }),
        {
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
          status: 400,
        },
      )
    }

    // Process each source
    for (const source of sourcesToScrape) {
      console.log(`🔍 Scraping source: ${source.name}`)
      
      try {
        const sourceResults = await scrapeFloridaSource(supabase, source, limit)
        
        results.push({
          source: source.name,
          success: true,
          found: sourceResults.found,
          saved: sourceResults.saved,
          tenders: sourceResults.tenders.slice(0, 5) // Show first 5 as examples
        })

        totalFound += sourceResults.found
        totalSaved += sourceResults.saved

      } catch (error) {
        console.error(`❌ Error scraping ${source.name}:`, error)
        errors.push(`${source.name}: ${error.message}`)
        
        results.push({
          source: source.name,
          success: false,
          error: error.message
        })
      }

      // Rate limiting between sources
      await new Promise(resolve => setTimeout(resolve, 3000))
    }

    return new Response(
      JSON.stringify({
        success: true,
        totalSources: sourcesToScrape.length,
        totalFound,
        totalSaved,
        results,
        errors: errors.length > 0 ? errors : undefined
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      },
    )

  } catch (error) {
    console.error('Error in scrape-florida-portals:', error)
    return new Response(
      JSON.stringify({
        success: false,
        error: error.message
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 500,
      },
    )
  }
})

async function scrapeFloridaSource(supabase: any, source: any, limit: number) {
  console.log(`🌐 Scraping ${source.name} at ${source.searchUrl}`)

  // Use Firecrawl v2 Structured Extraction for better results
  const extractResponse = await fetch('https://api.firecrawl.dev/v2/extract', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${FIRECRAWL_API_KEY}`
    },
    body: JSON.stringify({
      urls: [source.searchUrl],
      schema: {
        type: 'object',
        properties: {
          tenders: {
            type: 'array',
            items: {
              type: 'object',
              properties: {
                solicitation_number: { type: 'string', description: 'RFP/RFQ/ITB number' },
                title: { type: 'string', description: 'Tender title or description' },
                description: { type: 'string', description: 'Detailed description' },
                deadline: { type: 'string', description: 'Response deadline date' },
                agency: { type: 'string', description: 'Issuing agency/department' },
                contact_email: { type: 'string', description: 'Contact email' },
                contact_phone: { type: 'string', description: 'Contact phone' },
                estimated_value: { type: 'string', description: 'Contract value if available' },
                type: { type: 'string', description: 'RFP, RFQ, ITB, etc.' },
                url: { type: 'string', description: 'Direct link to tender details' }
              },
              required: ['title']
            }
          }
        }
      },
      prompt: `Extract all active procurement opportunities, RFPs, RFQs, ITBs, and solicitations from this Florida government procurement page. Include all tender details available.`,
      waitFor: 5000,
      timeout: 30000
    })
  })

  if (!extractResponse.ok) {
    // Fallback to basic scraping if extraction fails
    console.warn(`Extraction failed, falling back to basic scrape`)
    return await scrapeFloridaSourceBasic(supabase, source, limit)
  }

  const extractData = await extractResponse.json()
  
  if (!extractData.success || !extractData.data?.[0]?.tenders) {
    console.warn(`No structured data extracted, falling back to basic scrape`)
    return await scrapeFloridaSourceBasic(supabase, source, limit)
  }

  const tenders = extractData.data[0].tenders || []
  console.log(`📋 Extracted ${tenders.length} tenders from ${source.name}`)

  if (tenders.length === 0) {
    return { found: 0, saved: 0, tenders: [] }
  }

  // Prepare batch insert data according to SQL schema
  const tenderBatch = tenders.slice(0, limit).map(tender => ({
    // Use solicitation_number as external_id or generate one
    external_id: tender.solicitation_number || `FL-${source.name}-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`,
    title: tender.title || 'Untitled Florida Tender',
    description: tender.description || tender.title,
    source_url: tender.url || source.searchUrl,
    publication_date: new Date().toISOString(),
    deadline: tender.deadline ? new Date(tender.deadline).toISOString() : null,
    agency_name: tender.agency || source.name,
    type: tender.type || 'Florida State/Local',
    solicitation_number: tender.solicitation_number,
    value_estimate: tender.estimated_value ? parseFloat(tender.estimated_value.replace(/[^0-9.]/g, '')) : null,
    source_system: 'florida_portals',
    active: true,
    status: 'active',
    point_of_contact: {
      email: tender.contact_email,
      phone: tender.contact_phone
    },
    raw_data: tender,
    created_at: new Date().toISOString()
  }))

  // Batch upsert with proper conflict handling
  const { data, error } = await supabase
    .from('tenders')
    .upsert(tenderBatch, {
      onConflict: 'external_id',
      ignoreDuplicates: false
    })
    .select('id, external_id, title')

  if (error) {
    console.error(`❌ Database error: ${error.message}`)
    return { found: tenders.length, saved: 0, tenders: [], error: error.message }
  }

  const saved = data?.length || 0
  console.log(`✅ Saved ${saved} tenders from ${source.name}`)

  return {
    found: tenders.length,
    saved,
    tenders: data || []
  }
}

// Basic scraping fallback
async function scrapeFloridaSourceBasic(supabase: any, source: any, limit: number) {
  console.log(`📄 Basic scraping ${source.name}`)
  
  const scrapeResponse = await fetch('https://api.firecrawl.dev/v2/scrape', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${FIRECRAWL_API_KEY}`
    },
    body: JSON.stringify({
      url: source.searchUrl,
      formats: ['markdown'],
      onlyMainContent: true,
      waitFor: 5000,
      timeout: 30000
    })
  })

  if (!scrapeResponse.ok) {
    throw new Error(`Firecrawl API error: ${scrapeResponse.status}`)
  }

  const scrapeData = await scrapeResponse.json()
  
  if (!scrapeData.success) {
    throw new Error(`Firecrawl scraping failed: ${scrapeData.error}`)
  }

  const content = scrapeData.data?.markdown || ''
  console.log(`📄 Scraped ${content.length} characters`)

  // Use AI to parse if we have content
  const tenders = await parseFloridaTendersWithAI(content, source)
  
  if (tenders.length === 0) {
    return { found: 0, saved: 0, tenders: [] }
  }

  // Batch insert parsed tenders
  const tenderBatch = tenders.slice(0, limit).map(tender => ({
    external_id: `FL-${source.name}-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`,
    title: tender.title,
    description: tender.description || tender.title,
    source_url: tender.url || source.searchUrl,
    publication_date: tender.publishedDate || new Date().toISOString(),
    deadline: tender.deadline ? new Date(tender.deadline).toISOString() : null,
    agency_name: source.name,
    type: tender.type || 'Florida State/Local',
    source_system: 'florida_portals',
    active: true,
    status: 'active',
    raw_data: tender,
    created_at: new Date().toISOString()
  }))

  const { data, error } = await supabase
    .from('tenders')
    .upsert(tenderBatch, {
      onConflict: 'external_id',
      ignoreDuplicates: false  
    })
    .select('id, external_id, title')

  if (error) {
    console.error(`❌ Database error: ${error.message}`)
    return { found: tenders.length, saved: 0, tenders: [] }
  }

  return {
    found: tenders.length,
    saved: data?.length || 0,
    tenders: data || []
  }
}

async function parseFloridaTendersWithAI(content: string, source: any): Promise<any[]> {
  const OPENROUTER_API_KEY = CONFIG.OPENROUTER_API_KEY
  if (!OPENROUTER_API_KEY) {
    console.warn('No OpenRouter API key, falling back to regex parsing')
    return parseFloridaTendersLegacy(content, source)
  }

  try {
    const response = await fetch('https://openrouter.ai/api/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${OPENROUTER_API_KEY}`,
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://bidhunter.ai',
        'X-Title': 'BidHunter Florida Tender Extraction'
      },
      body: JSON.stringify({
        // Let OpenRouter auto-select the best model
        messages: [{
          role: 'system',
          content: `Extract ALL procurement opportunities from Florida government website content. Return ONLY a JSON object with "opportunities" array:
{
  "opportunities": [{
    "solicitation_number": "RFP/RFQ/ITB number if available",
    "title": "procurement title",
    "description": "detailed description",
    "type": "RFP|RFQ|ITB|IFB|RFI|Contract",
    "deadline": "YYYY-MM-DD or null",
    "agency": "issuing agency name",
    "estimated_value": "dollar amount if mentioned",
    "url": "specific tender URL if found",
    "publishedDate": "YYYY-MM-DD or current date"
  }]
}

Extract ALL: RFPs, RFQs, ITBs, IFBs, solicitations, bids, contracts, procurement opportunities. Include solicitation numbers, deadlines, contact info. Ignore navigation menus.`
        }, {
          role: 'user',
          content: `Source: ${source.name}\n\nExtract all tenders from:\n${content.slice(0, 8000)}`
        }],
        max_tokens: 3000,
        temperature: 0.3 // Lower temperature for more consistent extraction
      })
    })

    if (!response.ok) {
      const errorText = await response.text()
      throw new Error(`OpenRouter API error ${response.status}: ${errorText}`)
    }

    const result = await response.json()
    
    if (!result.choices?.[0]?.message?.content) {
      throw new Error('Invalid OpenRouter response structure')
    }
    
    let aiResponse = result.choices[0].message.content
    // Clean up response
    aiResponse = aiResponse.replace(/^```json\n?/, '').replace(/\n?```$/, '').trim()
    
    const extractedData = JSON.parse(aiResponse)
    
    return Array.isArray(extractedData.opportunities) ? extractedData.opportunities : []

  } catch (error) {
    console.error('AI parsing error:', error)
    return parseFloridaTendersLegacy(content, source)
  }
}

function parseFloridaTendersLegacy(content: string, source: any): any[] {
  // Different parsing strategies for different sources
  if (source.name.includes('MyFlorida')) {
    return parseMyFloridaMarketPlace(content)
  } else if (source.name.includes('Miami-Dade')) {
    return parseMiamiDade(content)
  } else if (source.name.includes('Broward')) {
    return parseBroward(content)
  } else {
    return parseGenericFlorida(content)
  }
}

function parseMyFloridaMarketPlace(content: string): any[] {
  const tenders: any[] = []
  
  // Look for common patterns in MyFloridaMarketPlace
  const patterns = [
    /RFP\s*[#:\-]?\s*(\d+[A-Z]*\d*)/gi,
    /ITB\s*[#:\-]?\s*(\d+[A-Z]*\d*)/gi,
    /Solicitation\s*[#:\-]?\s*(\d+[A-Z]*\d*)/gi,
    /Contract\s*[#:\-]?\s*(\d+[A-Z]*\d*)/gi
  ]

  const lines = content.split('\n')
  
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim()
    
    // Check for tender indicators
    for (const pattern of patterns) {
      const matches = line.match(pattern)
      if (matches) {
        // Look for title in surrounding lines
        const title = extractTitle(lines, i)
        const description = extractDescription(lines, i)
        const deadline = extractDeadline(lines, i)
        
        if (title) {
          tenders.push({
            title,
            description,
            deadline,
            type: 'Florida State Procurement',
            url: null,
            publishedDate: new Date().toISOString()
          })
        }
        break
      }
    }
  }

  return tenders
}

function parseMiamiDade(content: string): any[] {
  const tenders: any[] = []
  
  // Miami-Dade specific parsing
  const lines = content.split('\n')
  const keyWords = ['solicitation', 'rfp', 'rfq', 'itb', 'contract', 'bid']
  
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim().toLowerCase()
    
    if (keyWords.some(keyword => line.includes(keyword)) && line.length > 10 && line.length < 200) {
      const title = lines[i].trim()
      const description = extractDescription(lines, i)
      
      tenders.push({
        title,
        description: description || 'Miami-Dade County procurement opportunity',
        type: 'Miami-Dade County',
        deadline: null,
        url: null,
        publishedDate: new Date().toISOString()
      })
    }
  }

  return tenders.slice(0, 10) // Limit results
}

function parseBroward(content: string): any[] {
  const tenders: any[] = []
  
  // Broward County specific parsing
  const lines = content.split('\n')
  
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim()
    
    if (line.includes('RFP') || line.includes('ITB') || line.includes('RFQ')) {
      const title = line.length > 200 ? line.substring(0, 200) + '...' : line
      
      tenders.push({
        title,
        description: 'Broward County procurement opportunity',
        type: 'Broward County',
        deadline: null,
        url: null,
        publishedDate: new Date().toISOString()
      })
    }
  }

  return tenders.slice(0, 10)
}

function parseGenericFlorida(content: string): any[] {
  const tenders: any[] = []
  
  // Generic Florida procurement parsing
  const lines = content.split('\n')
  const procurementKeywords = [
    'request for proposal', 'rfp', 'rfq', 'itb', 'invitation to bid',
    'solicitation', 'contract opportunity', 'procurement', 'bid'
  ]

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim().toLowerCase()
    
    if (procurementKeywords.some(keyword => line.includes(keyword)) 
        && line.length > 20 && line.length < 300) {
      
      const title = lines[i].trim()
      
      tenders.push({
        title,
        description: 'Florida procurement opportunity',
        type: 'Florida Local Government',
        deadline: null,
        url: null,
        publishedDate: new Date().toISOString()
      })
    }
  }

  return tenders.slice(0, 5)
}

function extractTitle(lines: string[], index: number): string | null {
  // Look for title in current line and nearby lines
  for (let i = Math.max(0, index - 2); i <= Math.min(lines.length - 1, index + 2); i++) {
    const line = lines[i].trim()
    if (line.length > 10 && line.length < 200 && !line.match(/^\d+$/)) {
      return line
    }
  }
  return null
}

function extractDescription(lines: string[], index: number): string | null {
  // Look for description in following lines
  for (let i = index + 1; i < Math.min(lines.length, index + 5); i++) {
    const line = lines[i].trim()
    if (line.length > 30 && line.length < 500) {
      return line
    }
  }
  return null
}

function extractDeadline(lines: string[], index: number): string | null {
  // Look for date patterns in nearby lines
  const datePatterns = [
    /\d{1,2}\/\d{1,2}\/\d{4}/,
    /\d{4}-\d{2}-\d{2}/,
    /due\s*:?\s*([a-zA-Z]+ \d{1,2}, \d{4})/i
  ]

  for (let i = Math.max(0, index - 2); i <= Math.min(lines.length - 1, index + 5); i++) {
    const line = lines[i]
    for (const pattern of datePatterns) {
      const match = line.match(pattern)
      if (match) {
        return match[0]
      }
    }
  }
  
  return null
}

/* To test this function locally (when Deno is installed):
deno run --allow-net --allow-env index.ts
*/