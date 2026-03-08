import { NextApiRequest, NextApiResponse } from 'next'
import { createClient } from '@supabase/supabase-js'
import { SEED_TENDERS } from '../../lib/seed-data'

const supabase = createClient(
  process.env.SUPABASE_URL || 'https://iiuvcxvwzyottissoxks.supabase.co',
  process.env.SUPABASE_SERVICE_ROLE_KEY || ''
)

function filterLocal(params: Record<string, any>) {
  let results = [...SEED_TENDERS]
  const { q, source, state, status, naics, sort } = params

  if (q) {
    const query = q.toLowerCase()
    results = results.filter(
      (t) =>
        t.title.toLowerCase().includes(query) ||
        t.description.toLowerCase().includes(query) ||
        (t.agency_name || '').toLowerCase().includes(query) ||
        (t.solicitation_number || '').toLowerCase().includes(query)
    )
  }
  if (source) results = results.filter((t) => t.source_system === source)
  if (state) results = results.filter((t) => t.pop_state === state)
  if (status === 'active') results = results.filter((t) => t.active)
  else if (status) results = results.filter((t) => t.status === status)
  if (naics) results = results.filter((t) => t.naics_codes?.some((c: string) => c.includes(naics)))

  switch (sort) {
    case 'deadline':
      results.sort((a, b) => new Date(a.deadline).getTime() - new Date(b.deadline).getTime())
      break
    case 'value':
      results.sort((a, b) => (b.value_estimate || 0) - (a.value_estimate || 0))
      break
    default:
      results.sort((a, b) => new Date(b.publication_date).getTime() - new Date(a.publication_date).getTime())
  }
  return results
}

let supabaseOk: boolean | null = null

async function checkSupabase(): Promise<boolean> {
  if (supabaseOk !== null) return supabaseOk
  try {
    const { error } = await supabase.from('tenders').select('id', { count: 'exact', head: true })
    supabaseOk = !error
  } catch {
    supabaseOk = false
  }
  return supabaseOk
}

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  res.setHeader('Access-Control-Allow-Origin', '*')

  try {
    const live = await checkSupabase()

    // Stats
    if (req.query.stats === 'true') {
      if (live) {
        const { count: total } = await supabase.from('tenders').select('*', { count: 'exact', head: true })
        const { count: active } = await supabase.from('tenders').select('*', { count: 'exact', head: true }).eq('active', true)
        return res.json({ success: true, stats: { total: total || 0, active: active || 0, sources: 3 } })
      }
      return res.json({
        success: true,
        stats: { total: SEED_TENDERS.length, active: SEED_TENDERS.filter((t) => t.active).length, sources: 3 },
        mode: 'demo',
      })
    }

    const { q, source, state, status, naics, sort = 'newest', limit = '50', offset = '0' } = req.query

    // Try Supabase
    if (live) {
      let query = supabase.from('tenders').select('*', { count: 'exact' })
      if (q && typeof q === 'string' && q.trim()) {
        query = query.or(`title.ilike.%${q}%,description.ilike.%${q}%,agency_name.ilike.%${q}%,solicitation_number.ilike.%${q}%`)
      }
      if (source && typeof source === 'string') query = query.eq('source_system', source)
      if (state && typeof state === 'string') query = query.eq('pop_state', state)
      if (status === 'active') query = query.eq('active', true)
      else if (status && typeof status === 'string') query = query.eq('status', status)
      if (naics && typeof naics === 'string') query = query.contains('naics_codes', [naics])

      switch (sort) {
        case 'deadline': query = query.order('deadline', { ascending: true, nullsFirst: false }); break
        case 'value': query = query.order('value_estimate', { ascending: false, nullsFirst: false }); break
        default: query = query.order('publication_date', { ascending: false, nullsFirst: false })
      }

      const lim = Math.min(parseInt(limit as string) || 50, 100)
      const off = parseInt(offset as string) || 0
      query = query.range(off, off + lim - 1)

      const { data, error, count } = await query
      if (!error) {
        return res.json({ success: true, tenders: data || [], total: count || 0, limit: lim, offset: off })
      }
      console.error('Supabase error, falling back:', error.message)
    }

    // Fallback: seed data
    const results = filterLocal({ q, source, state, status, naics, sort })
    const lim = Math.min(parseInt(limit as string) || 50, 100)
    const off = parseInt(offset as string) || 0

    return res.json({
      success: true,
      tenders: results.slice(off, off + lim),
      total: results.length,
      limit: lim,
      offset: off,
      mode: 'demo',
    })
  } catch (error: any) {
    const results = filterLocal(req.query as any)
    return res.json({ success: true, tenders: results, total: results.length, mode: 'demo-fallback' })
  }
}
