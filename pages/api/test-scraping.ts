import { NextApiRequest, NextApiResponse } from 'next'
import { createClient } from '@supabase/supabase-js'

// Environment variables (add to Vercel)
const CONFIG = {
  SUPABASE_URL: process.env.SUPABASE_URL || 'https://iiuvcxvwzyottissoxks.supabase.co',
  SUPABASE_SERVICE_ROLE_KEY: process.env.SUPABASE_SERVICE_ROLE_KEY || 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlpdXZjeHZ3enlvdHRpc3NveGtzIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1MDg2MTk1OSwiZXhwIjoyMDY2NDM3OTU5fQ.F5XIAReidT4rxEtuPfqsX3PDgsQ7DHPZf3KW4U3Caps',
  FIRECRAWL_API_KEY: process.env.FIRECRAWL_API_KEY || 'fc-21eb4efa40646d51dbaf440ae2d71e8689cfa4',
  SAM_GOV_API_KEY: process.env.SAM_GOV_API_KEY || 'cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs',
}

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  // Enable CORS
  res.setHeader('Access-Control-Allow-Origin', '*')
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type')

  if (req.method === 'OPTIONS') {
    return res.status(200).end()
  }

  console.log('🔍 Environment check:', {
    SUPABASE_URL: !!CONFIG.SUPABASE_URL,
    SUPABASE_SERVICE_ROLE_KEY: !!CONFIG.SUPABASE_SERVICE_ROLE_KEY,
    FIRECRAWL_API_KEY: !!CONFIG.FIRECRAWL_API_KEY,
    SAM_GOV_API_KEY: !!CONFIG.SAM_GOV_API_KEY,
  })

  try {
    const { operation = 'test', source = 'sam-gov', limit = 2 } = req.query

    console.log(`📊 Operation: ${operation}, Source: ${source}, Limit: ${limit}`)

    switch (operation) {
      case 'test-api':
        return res.json(await testSamGovAPI(limit as string))
      case 'test-db':
        return res.json(await testDatabase())
      case 'scrape':
        return res.json(await fullScrapeTest(source as string, parseInt(limit as string)))
      default:
        return res.json({ 
          success: true, 
          message: 'Vercel scraping API ready',
          operations: ['test-api', 'test-db', 'scrape'],
          usage: '/api/test-scraping?operation=test-api&limit=2'
        })
    }

  } catch (error: any) {
    console.error('❌ Handler error:', error)
    return res.status(500).json({ 
      success: false, 
      error: error.message,
      stack: error.stack 
    })
  }
}

// Test SAM.gov API directly
async function testSamGovAPI(limit: string) {
  console.log('🔍 Testing SAM.gov API...')
  
  const formatSamDate = (date: Date) => {
    const month = (date.getMonth() + 1).toString().padStart(2, '0')
    const day = date.getDate().toString().padStart(2, '0')
    const year = date.getFullYear()
    return `${month}/${day}/${year}`
  }
  
  const params = new URLSearchParams({
    api_key: CONFIG.SAM_GOV_API_KEY,
    postedFrom: formatSamDate(new Date(Date.now() - 7 * 24 * 60 * 60 * 1000)),
    postedTo: formatSamDate(new Date()),
    ptype: 'o', // opportunities only
    limit: limit || '2'
  })

  const fullUrl = `https://api.sam.gov/opportunities/v2/search?${params}`
  console.log('🔍 SAM.gov URL:', fullUrl)
  
  const response = await fetch(fullUrl, { 
    headers: { 'Accept': 'application/json' } 
  })

  console.log('📊 Response:', response.status, response.statusText)
  
  if (!response.ok) {
    const errorText = await response.text()
    throw new Error(`SAM.gov API error: ${response.status} - ${errorText}`)
  }

  const data = await response.json()
  const opportunities = data.opportunitiesData || []

  return {
    success: true,
    api_status: response.status,
    total_found: opportunities.length,
    sample_data: opportunities.slice(0, 2).map((opp: any) => ({
      solicitation_number: opp.solicitationNumber,
      title: opp.title,
      agency: opp.fullParentPathName,
      deadline: opp.responseDeadLine,
      naics: opp.naicsCode
    })),
    full_url: fullUrl
  }
}

// Test database connection and schema
async function testDatabase() {
  console.log('🔍 Testing database connection...')
  
  const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)

  // Test 1: Connection
  const { data: connectionTest, error: connectionError } = await supabase
    .from('tenders')
    .select('count')
    .limit(1)

  if (connectionError) {
    throw new Error(`Database connection failed: ${connectionError.message}`)
  }

  // Test 2: Schema check
  const testInsert = {
    external_id: `test-${Date.now()}`,
    title: 'Test Tender',
    source_url: 'https://test.com'
  }

  const { data: insertTest, error: insertError } = await supabase
    .from('tenders')
    .insert(testInsert)
    .select('id')

  if (insertError) {
    return {
      success: false,
      connection: 'OK',
      schema_error: insertError.message,
      missing_columns: insertError.message.includes('column') ? 'Check SQL.md for correct schema' : null
    }
  }

  // Clean up test data
  if (insertTest?.[0]?.id) {
    await supabase.from('tenders').delete().eq('id', insertTest[0].id)
  }

  return {
    success: true,
    connection: 'OK',
    schema: 'OK',
    test_insert: 'OK (cleaned up)',
    current_tender_count: connectionTest?.length || 0
  }
}

// Full scraping test
async function fullScrapeTest(source: string, limit: number) {
  console.log(`🔍 Full scrape test: ${source}, limit: ${limit}`)
  
  const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)

  // Step 1: Get data from SAM.gov
  const apiResult = await testSamGovAPI(limit.toString())
  if (!apiResult.success) {
    throw new Error('SAM.gov API test failed')
  }

  // Step 2: Transform and insert to database
  const opportunities = apiResult.sample_data
  const dbTenders = opportunities.map((opp: any) => ({
    external_id: opp.solicitation_number || `sam-gov-${Date.now()}-${Math.random().toString(36).substring(2, 9)}`,
    title: opp.title || 'Untitled Tender',
    description: `Scraped via Vercel API test. Agency: ${opp.agency}. NAICS: ${opp.naics}`,
    source_url: 'https://sam.gov'
  }))

  // Step 3: Insert to database (basic insert)
  const { data: insertResult, error: insertError } = await supabase
    .from('tenders')
    .insert(dbTenders)
    .select('id, title, description')

  if (insertError) {
    throw new Error(`Database insert failed: ${insertError.message}`)
  }

  return {
    success: true,
    api_found: apiResult.total_found,
    db_saved: insertResult?.length || 0,
    saved_tenders: insertResult?.slice(0, 3),
    message: 'Full scraping pipeline working!'
  }
}