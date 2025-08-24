// Shared configuration for all Edge Functions

export const getConfig = () => ({
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || '',
  SAM_GOV_API_KEY: Deno.env.get('SAM_GOV_API_KEY') || ''
})

export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'
}

// Rate limiting configurations
export const RATE_LIMITS = {
  'sam.gov': { requestsPerMinute: 100, delayMs: 600 },
  'florida_portals': { requestsPerMinute: 10, delayMs: 6000 },
  'ted.europa.eu': { requestsPerMinute: 50, delayMs: 1200 },
  'firecrawl': { requestsPerMinute: 30, delayMs: 2000 },
  'openrouter': { requestsPerMinute: 60, delayMs: 1000 },
  'gemini': { requestsPerMinute: 60, delayMs: 1000 }
}

// Batch processing sizes
export const BATCH_SIZES = {
  embedding: 10,
  extraction: 5,
  database: 100,
  scraping: 25
}

// Tender extraction schema for all sources
export const UNIFIED_TENDER_SCHEMA = {
  type: 'object',
  properties: {
    solicitation_number: { type: 'string' },
    title: { type: 'string' },
    description: { type: 'string' },
    agency: { type: 'string' },
    deadline: { type: 'string' },
    value_estimate: { type: 'string' },
    naics_codes: { 
      type: 'array',
      items: { type: 'string' }
    },
    set_aside: { type: 'string' },
    contact: {
      type: 'object',
      properties: {
        email: { type: 'string' },
        phone: { type: 'string' },
        name: { type: 'string' }
      }
    },
    documents: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          title: { type: 'string' },
          url: { type: 'string' },
          type: { type: 'string' }
        }
      }
    },
    requirements: {
      type: 'array',
      items: { type: 'string' }
    }
  },
  required: ['title']
}