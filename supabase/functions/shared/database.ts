import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { getConfig } from './config.ts'

// Create Supabase client with service role
export const getSupabaseClient = () => {
  const config = getConfig()
  
  if (!config.SUPABASE_URL || !config.SUPABASE_SERVICE_ROLE_KEY) {
    throw new Error('Supabase credentials not configured')
  }
  
  return createClient(
    config.SUPABASE_URL,
    config.SUPABASE_SERVICE_ROLE_KEY,
    {
      auth: { persistSession: false },
      db: { schema: 'public' },
      global: {
        headers: { 'x-connection-pool': 'edge-functions' }
      }
    }
  )
}

// Helper for batch operations with error handling
export async function batchOperation<T>(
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

// Optimized tender upsert with deduplication
export async function upsertTenders(
  supabase: any,
  tenders: any[],
  sourceSystem: string
) {
  if (tenders.length === 0) {
    return { inserted: 0, updated: 0, errors: [] }
  }
  
  // Format tenders for database
  const formattedTenders = tenders.map(t => ({
    external_id: t.external_id || `${sourceSystem}-${Date.now()}-${Math.random().toString(36).substring(2, 9)}`,
    title: t.title || 'Untitled Tender',
    description: t.description,
    source_url: t.source_url || t.documents_url || t.url,
    agency_name: t.agency || t.agency_name,
    solicitation_number: t.solicitation_number,
    publication_date: t.publication_date || new Date().toISOString(),
    deadline: t.deadline ? new Date(t.deadline).toISOString() : null,
    naics_codes: Array.isArray(t.naics_codes) ? t.naics_codes : [],
    set_aside_code: t.set_aside || t.set_aside_code,
    value_estimate: parseValue(t.value_estimate || t.estimated_value),
    type: t.type,
    point_of_contact: formatContact(t.contact || t.point_of_contact),
    source_system: sourceSystem,
    active: true,
    status: 'active',
    raw_data: t.raw_data || t,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString()
  }))
  
  // Perform upsert
  const { data, error } = await supabase
    .from('tenders')
    .upsert(formattedTenders, {
      onConflict: 'external_id',
      ignoreDuplicates: false
    })
    .select('id, external_id, created_at, updated_at')
  
  if (error) {
    console.error('Upsert error:', error)
    return { inserted: 0, updated: 0, errors: [error.message] }
  }
  
  // Count inserted vs updated
  const now = Date.now()
  const inserted = data?.filter(d => 
    new Date(d.created_at).getTime() > now - 60000
  ).length || 0
  
  const updated = (data?.length || 0) - inserted
  
  return { inserted, updated, errors: [] }
}

// Helper to parse monetary values
function parseValue(value: any): number | null {
  if (!value) return null
  
  const cleaned = value.toString()
    .replace(/[^0-9.]/g, '')
    .replace(/\.(?=.*\.)/g, '') // Keep only last decimal point
  
  const parsed = parseFloat(cleaned)
  return isNaN(parsed) ? null : parsed
}

// Helper to format contact information
function formatContact(contact: any): any {
  if (!contact) return null
  
  if (typeof contact === 'string') {
    // Try to parse if it's a string
    return { raw: contact }
  }
  
  return {
    name: contact.name,
    email: contact.email,
    phone: contact.phone,
    raw: contact.raw
  }
}

// Check for existing tenders to avoid duplicates
export async function checkExistingTenders(
  supabase: any,
  externalIds: string[]
) {
  const { data } = await supabase
    .from('tenders')
    .select('external_id')
    .in('external_id', externalIds)
  
  return new Set(data?.map((d: any) => d.external_id) || [])
}

// Get tenders that need processing
export async function getTendersForProcessing(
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
      query = query.eq('active', true)
        .gte('deadline', new Date().toISOString())
      break
  }
  
  const { data, error } = await query.limit(limit)
  
  if (error) {
    console.error(`Error fetching tenders for ${processType}:`, error)
    return []
  }
  
  return data || []
}