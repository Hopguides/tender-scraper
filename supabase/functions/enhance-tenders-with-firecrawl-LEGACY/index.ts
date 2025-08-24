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

interface FirecrawlResponse {
  success: boolean;
  data?: {
    markdown?: string;
    extract?: {
      description?: string;
      deadline?: string;
      value?: string;
      location?: string;
      requirements?: string[];
      contact?: string;
    };
  };
  error?: string;
}

interface TenderData {
  id: string;
  title: string;
  source_url: string;
  solicitation_number?: string;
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

    const { tender_id, batch_size = 5 } = await req.json()

    let results: any[] = []

    if (tender_id) {
      // Process single tender
      const result = await processSingleTender(supabase, tender_id)
      results = [result]
    } else {
      // Process batch of tenders without descriptions
      results = await processBatchTenders(supabase, batch_size)
    }

    return new Response(
      JSON.stringify({
        success: true,
        processed: results.length,
        successful: results.filter(r => r.success).length,
        failed: results.filter(r => !r.success).length,
        results: results
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      },
    )

  } catch (error) {
    console.error('Error in enhance-tenders-with-firecrawl:', error)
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

async function processSingleTender(supabase: any, tender_id: string) {
  try {
    // Get tender data
    const { data: tender, error: fetchError } = await supabase
      .from('tenders')
      .select('id, title, source_url, solicitation_number')
      .eq('id', tender_id)
      .single()

    if (fetchError || !tender) {
      return {
        success: false,
        tender_id,
        error: 'Tender not found'
      }
    }

    // Enhance tender with Firecrawl
    const enhancement = await enhanceTenderWithFirecrawl(tender)
    
    if (!enhancement.success) {
      return {
        success: false,
        tender_id,
        title: tender.title,
        error: enhancement.error
      }
    }

    // Update database
    const { error: updateError } = await supabase
      .from('tenders')
      .update({
        description: enhancement.data.description,
        deadline: enhancement.data.deadline,
        value_estimate: enhancement.data.value,
        location: enhancement.data.location,
        raw_content: enhancement.data.raw_content,
        enhanced_at: new Date().toISOString(),
        enhancement_status: 'completed'
      })
      .eq('id', tender_id)

    if (updateError) {
      return {
        success: false,
        tender_id,
        title: tender.title,
        error: `Database update failed: ${updateError.message}`
      }
    }

    return {
      success: true,
      tender_id,
      title: tender.title,
      solicitation_number: tender.solicitation_number,
      extracted_data: enhancement.data
    }

  } catch (error) {
    return {
      success: false,
      tender_id,
      error: error.message
    }
  }
}

async function processBatchTenders(supabase: any, batch_size: number) {
  try {
    // Get tenders without descriptions
    const { data: tenders, error: fetchError } = await supabase
      .from('tenders')
      .select('id, title, source_url, solicitation_number')
      .is('description', null)
      .eq('active', true)
      .limit(batch_size)

    if (fetchError) {
      throw new Error(`Failed to fetch tenders: ${fetchError.message}`)
    }

    if (!tenders || tenders.length === 0) {
      return [{
        success: true,
        message: 'No tenders found needing enhancement'
      }]
    }

    console.log(`Processing ${tenders.length} tenders with Firecrawl`)

    const results = []
    
    for (let i = 0; i < tenders.length; i++) {
      const tender = tenders[i]
      console.log(`[${i + 1}/${tenders.length}] Processing: ${tender.title}`)

      // Process individual tender
      const result = await processSingleTender(supabase, tender.id)
      results.push(result)

      // Rate limiting - wait 3 seconds between requests
      if (i < tenders.length - 1) {
        await new Promise(resolve => setTimeout(resolve, 3000))
      }
    }

    return results

  } catch (error) {
    return [{
      success: false,
      error: error.message
    }]
  }
}

async function enhanceTenderWithFirecrawl(tender: TenderData): Promise<{ success: boolean; data?: any; error?: string }> {
  const FIRECRAWL_API_KEY = CONFIG.FIRECRAWL_API_KEY
  if (!FIRECRAWL_API_KEY) {
    throw new Error('Missing FIRECRAWL_API_KEY environment variable')
  }
  
  try {
    console.log(`Scraping URL: ${tender.source_url}`)

    // Firecrawl API call
    const firecrawlResponse = await fetch('https://api.firecrawl.dev/v0/scrape', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${FIRECRAWL_API_KEY}`
      },
      body: JSON.stringify({
        url: tender.source_url,
        formats: ['markdown'],
        onlyMainContent: true,
        waitFor: 3000
      })
    })

    if (!firecrawlResponse.ok) {
      const errorText = await firecrawlResponse.text()
      console.error(`Firecrawl API error: ${firecrawlResponse.status} - ${errorText}`)
      return {
        success: false,
        error: `Firecrawl API error: ${firecrawlResponse.status}`
      }
    }

    const firecrawlData: FirecrawlResponse = await firecrawlResponse.json()

    if (!firecrawlData.success) {
      console.error(`Firecrawl scraping failed: ${firecrawlData.error}`)
      return {
        success: false,
        error: `Firecrawl scraping failed: ${firecrawlData.error}`
      }
    }

    // Get markdown content
    const markdown = firecrawlData.data?.markdown || ''

    // Use AI-powered extraction if available, otherwise fallback to regex
    const processedData = await extractWithAI(markdown, tender.title)

    console.log(`Successfully extracted data for tender: ${tender.title}`)

    return {
      success: true,
      data: processedData
    }

  } catch (error) {
    console.error(`Error enhancing tender ${tender.title}:`, error)
    return {
      success: false,
      error: error.message
    }
  }
}

async function extractWithAI(markdown: string, title: string): Promise<any> {
  const OPENROUTER_API_KEY = CONFIG.OPENROUTER_API_KEY
  if (!OPENROUTER_API_KEY) {
    console.warn('No OpenRouter API key, falling back to regex parsing')
    return {
      description: extractDescriptionFromMarkdown(markdown) || 'Content scraped successfully',
      deadline: extractDeadlineFromMarkdown(markdown),
      value: extractValueFromMarkdown(markdown),
      location: extractLocationFromMarkdown(markdown),
      requirements: [],
      contact: extractContactFromMarkdown(markdown),
      raw_content: markdown
    }
  }

  try {
    const response = await fetch('https://openrouter.ai/api/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${OPENROUTER_API_KEY}`,
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://bidhunter.ai',
        'X-Title': 'BidHunter AI Tender Extraction'
      },
      body: JSON.stringify({
        messages: [{
          role: 'system',
          content: `Extract tender information from the provided content and return ONLY a JSON object with these exact fields:
{
  "description": "brief description of work/services",
  "deadline": "deadline date if found (YYYY-MM-DD format)",
  "value": "estimated contract value if mentioned",
  "location": "work location/address",
  "contact": "contact information",
  "requirements": ["key requirements as array"],
  "raw_content": "original markdown content"
}

If any field cannot be determined, use null. Be concise and accurate.`
        }, {
          role: 'user',
          content: `Title: ${title}\n\nContent:\n${markdown.slice(0, 4000)}`
        }],
        max_tokens: 1000
      })
    })

    if (!response.ok) {
      throw new Error(`OpenRouter API error: ${response.status}`)
    }

    const result = await response.json()
    const extractedData = JSON.parse(result.choices[0].message.content)
    
    return {
      ...extractedData,
      raw_content: markdown
    }

  } catch (error) {
    console.error('AI extraction failed, falling back to regex:', error)
    return {
      description: extractDescriptionFromMarkdown(markdown) || 'Content scraped successfully',
      deadline: extractDeadlineFromMarkdown(markdown),
      value: extractValueFromMarkdown(markdown),
      location: extractLocationFromMarkdown(markdown),
      requirements: [],
      contact: extractContactFromMarkdown(markdown),
      raw_content: markdown
    }
  }
}

function extractDescriptionFromMarkdown(markdown: string): string | null {
  if (!markdown) return null
  
  // Try to find description sections in markdown
  const lines = markdown.split('\n')
  let description = ''
  let inDescriptionSection = false
  
  for (const line of lines) {
    const lowerLine = line.toLowerCase()
    
    // Look for description-like sections
    if (lowerLine.includes('description') || 
        lowerLine.includes('statement of work') || 
        lowerLine.includes('scope of work') || 
        lowerLine.includes('requirements')) {
      inDescriptionSection = true
      continue
    }
    
    // Stop at next section
    if (inDescriptionSection && line.startsWith('#') && description.length > 100) {
      break
    }
    
    if (inDescriptionSection && line.trim()) {
      description += line + ' '
    }
  }
  
  return description.trim() || null
}

function extractDeadlineFromMarkdown(markdown: string): string | null {
  if (!markdown) return null
  
  // Look for date patterns
  const datePatterns = [
    /deadline[:\s]+([A-Za-z]+ \d{1,2}, \d{4})/i,
    /due date[:\s]+([A-Za-z]+ \d{1,2}, \d{4})/i,
    /closing date[:\s]+([A-Za-z]+ \d{1,2}, \d{4})/i,
    /(\d{1,2}\/\d{1,2}\/\d{4})/,
    /(\d{4}-\d{2}-\d{2})/,
  ]
  
  for (const pattern of datePatterns) {
    const match = markdown.match(pattern)
    if (match) {
      return match[1]
    }
  }
  
  return null
}

function extractValueFromMarkdown(markdown: string): string | null {
  if (!markdown) return null
  
  const valuePatterns = [
    /contract value[:\s]+\$?([\d,]+)/i,
    /estimated value[:\s]+\$?([\d,]+)/i,
    /budget[:\s]+\$?([\d,]+)/i,
    /amount[:\s]+\$?([\d,]+)/i,
    /\$\s*([\d,]+)/,
  ]
  
  for (const pattern of valuePatterns) {
    const match = markdown.match(pattern)
    if (match) {
      return `$${match[1]}`
    }
  }
  
  return null
}

function extractLocationFromMarkdown(markdown: string): string | null {
  if (!markdown) return null
  
  const locationPatterns = [
    /place of performance[:\s]+([^\n]+)/i,
    /location[:\s]+([^\n]+)/i,
    /delivery to[:\s]+([^\n]+)/i,
    /work location[:\s]+([^\n]+)/i,
  ]
  
  for (const pattern of locationPatterns) {
    const match = markdown.match(pattern)
    if (match) {
      return match[1].trim()
    }
  }
  
  return null
}

function extractContactFromMarkdown(markdown: string): string | null {
  if (!markdown) return null
  
  const contactPatterns = [
    /contact[:\s]+([^\n]+)/i,
    /point of contact[:\s]+([^\n]+)/i,
    /contracting officer[:\s]+([^\n]+)/i,
    /[\w\.\-]+@[\w\.\-]+\.\w+/,
  ]
  
  for (const pattern of contactPatterns) {
    const match = markdown.match(pattern)
    if (match) {
      return match[1] || match[0]
    }
  }
  
  return null
}

/* To test this function locally (when Deno is installed):
deno run --allow-net --allow-env index.ts
*/