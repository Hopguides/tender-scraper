import { serve } from "https://deno.land/std@0.177.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ============= SHARED CONFIG =============
const getConfig = () => ({
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || Deno.env.get('SUPABASE_DB_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
})

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'
}

const BATCH_SIZES = {
  embedding: 10,
  extraction: 5,
  database: 100
}

const RATE_LIMITS = {
  openrouter: { delayMs: 1000 },
  firecrawl: { delayMs: 2000 }
}

// Create Supabase client
const getSupabaseClient = () => {
  const config = getConfig()
  if (!config.SUPABASE_URL || !config.SUPABASE_SERVICE_ROLE_KEY) {
    throw new Error('Supabase credentials not configured')
  }
  return createClient(config.SUPABASE_URL, config.SUPABASE_SERVICE_ROLE_KEY, {
    auth: { persistSession: false }
  })
}

// Batch operation helper
async function batchOperation<T>(
  items: T[],
  batchSize: number,
  operation: (batch: T[]) => Promise<any>
) {
  const results = []
  const errors = []
  
  for (let i = 0; i < items.length; i += batchSize) {
    const batch = items.slice(i, i + batchSize)
    try {
      const result = await operation(batch)
      results.push(result)
    } catch (error) {
      console.error(`Batch operation error:`, error)
      errors.push({ batch: i / batchSize, error: error.message })
    }
  }
  
  return { results, errors }
}

// Get tenders for processing
async function getTendersForProcessing(
  supabase: any,
  processType: 'embedding' | 'enrichment' | 'matching',
  limit = 10
) {
  let query = supabase.from('tenders').select('*')
  
  switch (processType) {
    case 'embedding':
      query = query.is('embedding', null)
      break
    case 'enrichment':
      query = query.or('description.is.null,naics_codes.is.null')
      break
    case 'matching':
      query = query.eq('active', true).gte('deadline', new Date().toISOString())
      break
  }
  
  const { data, error } = await query.limit(limit)
  return error ? [] : (data || [])
}

// ============= MAIN HANDLER =============
serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Parse request body with error handling
    const requestBody = await req.json().catch(() => ({}))
    const { task, target, ids, options = {} } = requestBody
    
    console.log(`🤖 AI Processor - Task: ${task}, Target: ${target}, IDs: ${ids?.length || 'auto'}`)
    console.log(`🔍 Full request body:`, requestBody)
    
    if (!task) {
      throw new Error(`Missing required parameter: task. Received: ${JSON.stringify(requestBody)}`)
    }
    
    const supabase = getSupabaseClient()
    const config = getConfig()
    
    let result
    switch (task) {
      case 'embed':
        result = await generateEmbeddings(supabase, target, ids, options)
        break
      case 'extract':
        result = await extractCapabilities(supabase, target, ids, options)
        break
      case 'match':
        result = await calculateMatches(supabase, target, ids, options)
        break
      case 'analyze':
        result = await analyzeDocuments(supabase, target, ids, options)
        break
      default:
        throw new Error(`Unknown task: ${task}`)
    }
    
    return new Response(
      JSON.stringify({ success: true, ...result }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
    
  } catch (error) {
    console.error('AI Processor Error:', error)
    return new Response(
      JSON.stringify({ success: false, error: error.message }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 500 }
    )
  }
})

// ============= EMBEDDINGS GENERATION =============
async function generateEmbeddings(
  supabase: any,
  target: string,
  ids: string[] | null,
  options: any
) {
  const config = getConfig()
  
  if (!config.GEMINI_API_KEY) {
    throw new Error('GEMINI_API_KEY not configured')
  }
  
  // Get records to process
  let records = []
  
  if (ids && ids.length > 0) {
    // Specific IDs requested
    const { data } = await supabase
      .from(target)
      .select('*')
      .in('id', ids)
    records = data || []
  } else {
    // Auto-fetch records without embeddings
    if (target === 'tenders') {
      records = await getTendersForProcessing(supabase, 'embedding', options.limit || 20)
    } else if (target === 'company_capabilities') {
      const { data } = await supabase
        .from('company_capabilities')
        .select('*')
        .is('embedding', null)
        .limit(options.limit || 20)
      records = data || []
    }
  }
  
  if (records.length === 0) {
    return { processed: 0, message: 'No records to process' }
  }
  
  console.log(`📊 Processing ${records.length} embeddings for ${target}`)
  
  // Batch process embeddings
  const results = await batchOperation(
    records,
    BATCH_SIZES.embedding,
    async (batch) => {
      const embeddings = await Promise.all(
        batch.map(record => generateGeminiEmbedding(record, target))
      )
      
      // Update records with embeddings
      const updates = batch.map((record, index) => ({
        id: record.id,
        embedding: embeddings[index],
        updated_at: new Date().toISOString()
      }))
      
      // Batch update
      for (const update of updates) {
        await supabase
          .from(target)
          .update({
            embedding: update.embedding,
            updated_at: update.updated_at
          })
          .eq('id', update.id)
      }
      
      return updates.length
    }
  )
  
  const totalProcessed = results.results.reduce((sum: number, count: any) => sum + count, 0)
  
  return {
    processed: totalProcessed,
    errors: results.errors,
    message: `Generated ${totalProcessed} embeddings for ${target}`
  }
}

// ============= CAPABILITY EXTRACTION =============
async function extractCapabilities(
  supabase: any,
  target: string,
  ids: string[] | null,
  options: any
) {
  const config = getConfig()
  
  if (!config.OPENROUTER_API_KEY) {
    throw new Error('OPENROUTER_API_KEY not configured')
  }
  
  // Get companies to process
  let companies = []
  
  if (ids && ids.length > 0) {
    const { data } = await supabase
      .from('companies')
      .select('*')
      .in('id', ids)
    companies = data || []
  } else {
    const { data } = await supabase
      .from('companies')
      .select('*')
      .limit(options.limit || 5)
    companies = data || []
  }
  
  if (companies.length === 0) {
    return { processed: 0, message: 'No companies to process' }
  }
  
  const allCapabilities = []
  
  for (const company of companies) {
    console.log(`🔍 Extracting capabilities for ${company.name}`)
    
    try {
      // Build context from company data
      const context = buildCompanyContext(company)
      
      // Extract with AI
      const capabilities = await extractWithOpenRouter(context)
      
      // Save capabilities
      if (capabilities.length > 0) {
        const formattedCaps = capabilities.map((cap: any) => ({
          company_id: company.id,
          capability_type: cap.type || 'service',
          name: cap.name,
          description: cap.description,
          naics_code: cap.naics_code,
          proficiency_level: cap.proficiency_level || 'expert',
          years_experience: cap.years_experience,
          created_at: new Date().toISOString()
        }))
        
        const { data, error } = await supabase
          .from('company_capabilities')
          .insert(formattedCaps)
          .select('id')
        
        if (!error && data) {
          allCapabilities.push(...data)
        }
      }
      
    } catch (error) {
      console.error(`Error extracting capabilities for ${company.name}:`, error)
    }
    
    // Rate limiting
    await new Promise(resolve => setTimeout(resolve, RATE_LIMITS.openrouter.delayMs))
  }
  
  return {
    processed: companies.length,
    extracted: allCapabilities.length,
    message: `Extracted ${allCapabilities.length} capabilities from ${companies.length} companies`
  }
}

// ============= MATCH CALCULATION =============
async function calculateMatches(
  supabase: any,
  target: string,
  ids: string[] | null,
  options: any
) {
  const threshold = options.threshold || 0.3
  
  // Get companies to match
  let companies = []
  
  if (ids && ids.length > 0) {
    const { data } = await supabase
      .from('companies')
      .select('*, company_capabilities(*)')
      .in('id', ids)
    companies = data || []
  } else {
    const { data } = await supabase
      .from('companies')
      .select('*, company_capabilities(*)')
      .limit(options.limit || 10)
    companies = data || []
  }
  
  if (companies.length === 0) {
    return { processed: 0, message: 'No companies to process' }
  }
  
  // Get active tenders with embeddings
  const { data: tenders } = await supabase
    .from('tenders')
    .select('*')
    .eq('active', true)
    .not('embedding', 'is', null)
    .gte('deadline', new Date().toISOString())
    .limit(100)
  
  if (!tenders || tenders.length === 0) {
    return { processed: 0, message: 'No active tenders with embeddings' }
  }
  
  console.log(`🎯 Calculating matches for ${companies.length} companies against ${tenders.length} tenders`)
  
  const allMatches = []
  
  for (const company of companies) {
    // Get company embedding (average of capability embeddings)
    const companyEmbedding = await getCompanyEmbedding(company, supabase)
    
    if (!companyEmbedding) {
      console.log(`⚠️ No embedding for company ${company.name}`)
      continue
    }
    
    // Calculate matches
    const matches = []
    
    for (const tender of tenders) {
      if (tender.embedding) {
        const similarity = cosineSimilarity(companyEmbedding, tender.embedding)
        
        if (similarity >= threshold) {
          // Apply business rules
          const naicsMatch = checkNaicsMatch(company, tender)
          const locationMatch = checkLocationMatch(company, tender)
          const setAsideCompatible = checkSetAsideCompatibility(company, tender)
          
          const finalScore = calculateFinalScore(
            similarity,
            naicsMatch,
            locationMatch,
            setAsideCompatible
          )
          
          matches.push({
            company_id: company.id,
            tender_id: tender.id,
            similarity_score: similarity,
            naics_match_bonus: naicsMatch ? 0.1 : 0,
            location_match_bonus: locationMatch ? 0.1 : 0,
            set_aside_penalty: !setAsideCompatible ? -0.3 : 0,
            final_score: finalScore,
            confidence_level: getConfidenceLevel(finalScore),
            matching_capabilities: company.company_capabilities
              ?.filter((cap: any) => cap.embedding)
              .map((cap: any) => cap.id),
            created_at: new Date().toISOString()
          })
        }
      }
    }
    
    // Batch insert matches
    if (matches.length > 0) {
      const { data, error } = await supabase
        .from('tender_matches')
        .upsert(matches, {
          onConflict: 'company_id,tender_id'
        })
        .select('id')
      
      if (!error && data) {
        allMatches.push(...data)
      }
    }
  }
  
  return {
    processed: companies.length,
    matches: allMatches.length,
    message: `Created ${allMatches.length} matches for ${companies.length} companies`
  }
}

// ============= DOCUMENT ANALYSIS =============
async function analyzeDocuments(
  supabase: any,
  target: string,
  ids: string[] | null,
  options: any
) {
  const config = getConfig()
  
  if (!config.FIRECRAWL_API_KEY || !config.OPENROUTER_API_KEY) {
    throw new Error('FIRECRAWL_API_KEY and OPENROUTER_API_KEY required')
  }
  
  // Get tenders to analyze
  let tenders = []
  
  if (ids && ids.length > 0) {
    const { data } = await supabase
      .from('tenders')
      .select('*')
      .in('id', ids)
    tenders = data || []
  } else {
    const { data } = await supabase
      .from('tenders')
      .select('*')
      .is('requirements_extracted', null)
      .not('source_url', 'is', null)
      .limit(options.limit || 5)
    tenders = data || []
  }
  
  if (tenders.length === 0) {
    return { processed: 0, message: 'No tenders to analyze' }
  }
  
  let analyzed = 0
  
  for (const tender of tenders) {
    console.log(`📄 Analyzing documents for tender: ${tender.title}`)
    
    try {
      // Extract document content with Firecrawl
      const documentContent = await extractDocumentContent(tender.source_url)
      
      if (documentContent) {
        // Analyze with AI
        const analysis = await analyzeWithOpenRouter(documentContent, tender)
        
        // Update tender with extracted requirements
        await supabase
          .from('tenders')
          .update({
            requirements_extracted: analysis,
            updated_at: new Date().toISOString()
          })
          .eq('id', tender.id)
        
        analyzed++
      }
      
    } catch (error) {
      console.error(`Error analyzing tender ${tender.id}:`, error)
    }
    
    // Rate limiting
    await new Promise(resolve => setTimeout(resolve, RATE_LIMITS.firecrawl.delayMs))
  }
  
  return {
    processed: tenders.length,
    analyzed,
    message: `Analyzed ${analyzed} of ${tenders.length} tenders`
  }
}

// ============= HELPER FUNCTIONS =============

async function generateGeminiEmbedding(record: any, target: string): Promise<number[]> {
  const config = getConfig()
  
  // Build text for embedding
  let text = ''
  
  if (target === 'tenders') {
    text = `${record.title} ${record.description || ''} ${record.agency_name || ''} ${record.naics_codes?.join(' ') || ''}`
  } else if (target === 'company_capabilities') {
    text = `${record.name} ${record.description || ''} ${record.naics_code || ''}`
  } else {
    text = JSON.stringify(record)
  }
  
  // Limit text length
  text = text.slice(0, 1000)
  
  try {
    const response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/text-embedding-004:embedContent?key=${config.GEMINI_API_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model: 'models/text-embedding-004',
          content: { parts: [{ text }] },
          outputDimensionality: 768
        })
      }
    )
    
    if (!response.ok) {
      throw new Error(`Gemini API error: ${response.status}`)
    }
    
    const result = await response.json()
    return result.embedding.values
    
  } catch (error) {
    console.error('Gemini embedding error:', error)
    // Return zero vector on error
    return new Array(768).fill(0)
  }
}

async function extractWithOpenRouter(context: string): Promise<any[]> {
  const config = getConfig()
  
  try {
    const response = await fetch('https://openrouter.ai/api/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${config.OPENROUTER_API_KEY}`,
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://bidhunter.ai',
        'X-Title': 'BidHunter Capability Extraction'
      },
      body: JSON.stringify({
        messages: [{
          role: 'system',
          content: `Extract specific capabilities, certifications, and competencies from company information. Return ONLY a JSON array of capabilities.`
        }, {
          role: 'user',
          content: `Extract capabilities from:\n${context}\n\nReturn format:\n[{"type": "service|product|certification", "name": "...", "description": "...", "naics_code": "...", "years_experience": N}]`
        }],
        max_tokens: 2000,
        temperature: 0.3
      })
    })
    
    if (!response.ok) {
      throw new Error(`OpenRouter API error: ${response.status}`)
    }
    
    const result = await response.json()
    const content = result.choices[0].message.content
    
    // Parse JSON from response
    const cleaned = content.replace(/```json\n?/g, '').replace(/```/g, '').trim()
    return JSON.parse(cleaned)
    
  } catch (error) {
    console.error('OpenRouter extraction error:', error)
    return []
  }
}

async function extractDocumentContent(url: string): Promise<string | null> {
  const config = getConfig()
  
  try {
    const response = await fetch('https://api.firecrawl.dev/v2/scrape', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${config.FIRECRAWL_API_KEY}`
      },
      body: JSON.stringify({
        url,
        formats: ['markdown'],
        onlyMainContent: true,
        includeTags: ['p', 'h1', 'h2', 'h3', 'ul', 'ol', 'table'],
        timeout: 30000
      })
    })
    
    if (!response.ok) {
      throw new Error(`Firecrawl API error: ${response.status}`)
    }
    
    const result = await response.json()
    return result.data?.markdown || null
    
  } catch (error) {
    console.error('Firecrawl document extraction error:', error)
    return null
  }
}

async function analyzeWithOpenRouter(content: string, tender: any): Promise<any> {
  const config = getConfig()
  
  try {
    const response = await fetch('https://openrouter.ai/api/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${config.OPENROUTER_API_KEY}`,
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://bidhunter.ai',
        'X-Title': 'BidHunter Document Analysis'
      },
      body: JSON.stringify({
        messages: [{
          role: 'system',
          content: `Analyze tender documents and extract key requirements, evaluation criteria, and important details.`
        }, {
          role: 'user',
          content: `Analyze this tender document for "${tender.title}":\n\n${content.slice(0, 4000)}\n\nExtract: requirements, evaluation criteria, key dates, submission requirements, and any special conditions.`
        }],
        max_tokens: 2000,
        temperature: 0.3
      })
    })
    
    if (!response.ok) {
      throw new Error(`OpenRouter API error: ${response.status}`)
    }
    
    const result = await response.json()
    const analysis = result.choices[0].message.content
    
    return {
      analyzed_at: new Date().toISOString(),
      raw_analysis: analysis,
      extracted_requirements: parseRequirements(analysis),
      document_length: content.length
    }
    
  } catch (error) {
    console.error('Document analysis error:', error)
    return null
  }
}

function buildCompanyContext(company: any): string {
  const parts = [
    `Company: ${company.name}`,
    company.description ? `Description: ${company.description}` : '',
    company.industry ? `Industry: ${company.industry}` : '',
    company.certifications ? `Certifications: ${JSON.stringify(company.certifications)}` : '',
    company.size ? `Size: ${company.size}` : '',
    company.founded_year ? `Founded: ${company.founded_year}` : ''
  ]
  
  return parts.filter(Boolean).join('\n')
}

async function getCompanyEmbedding(company: any, supabase: any): Promise<number[] | null> {
  // If company has capabilities with embeddings, average them
  if (company.company_capabilities && company.company_capabilities.length > 0) {
    const embeddings = company.company_capabilities
      .filter((cap: any) => cap.embedding)
      .map((cap: any) => cap.embedding)
    
    if (embeddings.length > 0) {
      return averageVectors(embeddings)
    }
  }
  
  // Otherwise generate from company description
  if (company.description) {
    return generateGeminiEmbedding(company, 'companies')
  }
  
  return null
}

function averageVectors(vectors: number[][]): number[] {
  const dim = vectors[0].length
  const result = new Array(dim).fill(0)
  
  for (const vector of vectors) {
    for (let i = 0; i < dim; i++) {
      result[i] += vector[i]
    }
  }
  
  for (let i = 0; i < dim; i++) {
    result[i] /= vectors.length
  }
  
  return result
}

function cosineSimilarity(a: number[], b: number[]): number {
  let dotProduct = 0
  let normA = 0
  let normB = 0
  
  for (let i = 0; i < a.length; i++) {
    dotProduct += a[i] * b[i]
    normA += a[i] * a[i]
    normB += b[i] * b[i]
  }
  
  return dotProduct / (Math.sqrt(normA) * Math.sqrt(normB))
}

function checkNaicsMatch(company: any, tender: any): boolean {
  if (!tender.naics_codes || tender.naics_codes.length === 0) return false
  
  // Check company capabilities for NAICS matches
  if (company.company_capabilities) {
    for (const cap of company.company_capabilities) {
      if (cap.naics_code && tender.naics_codes.includes(cap.naics_code)) {
        return true
      }
    }
  }
  
  return false
}

function checkLocationMatch(company: any, tender: any): boolean {
  if (!company.address || !tender.pop_state) return false
  
  const companyState = company.address?.state
  return companyState === tender.pop_state
}

function checkSetAsideCompatibility(company: any, tender: any): boolean {
  if (!tender.set_aside_code) return true // No set-aside = compatible
  
  // Check company certifications
  const certs = company.certifications || []
  const setAside = tender.set_aside_code.toLowerCase()
  
  if (setAside.includes('small') && company.size !== 'small') return false
  if (setAside.includes('wosb') && !certs.some((c: any) => c.type === 'WOSB')) return false
  if (setAside.includes('sdvosb') && !certs.some((c: any) => c.type === 'SDVOSB')) return false
  
  return true
}

function calculateFinalScore(
  similarity: number,
  naicsMatch: boolean,
  locationMatch: boolean,
  setAsideCompatible: boolean
): number {
  let score = similarity
  
  if (naicsMatch) score += 0.1
  if (locationMatch) score += 0.1
  if (!setAsideCompatible) score -= 0.3
  
  return Math.max(0, Math.min(1, score))
}

function getConfidenceLevel(score: number): string {
  if (score >= 0.7) return 'high'
  if (score >= 0.5) return 'medium'
  return 'low'
}

function parseRequirements(analysis: string): string[] {
  const requirements = []
  
  // Simple extraction of bullet points or numbered items
  const lines = analysis.split('\n')
  
  for (const line of lines) {
    const trimmed = line.trim()
    if (trimmed.match(/^[-•*]|\d+\./)) {
      requirements.push(trimmed.replace(/^[-•*]\s*|\d+\.\s*/, ''))
    }
  }
  
  return requirements
}