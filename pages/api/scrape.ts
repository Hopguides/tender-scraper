import { NextApiRequest, NextApiResponse } from 'next'
import { createClient } from '@supabase/supabase-js'

const CONFIG = {
  SUPABASE_URL: process.env.SUPABASE_URL || 'https://iiuvcxvwzyottissoxks.supabase.co',
  SUPABASE_SERVICE_ROLE_KEY: process.env.SUPABASE_SERVICE_ROLE_KEY || '',
  SAM_GOV_API_KEY: process.env.SAM_GOV_API_KEY || '',
}

const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  res.setHeader('Access-Control-Allow-Origin', '*')

  try {
    const { source = 'sam-gov', limit = '10', keywords } = req.query

    if (source === 'sam-gov') {
      const result = await scrapeSamGov(
        parseInt(limit as string) || 10,
        keywords as string
      )
      return res.json(result)
    }

    return res.json({
      success: false,
      error: `Unknown source: ${source}`,
      available: ['sam-gov'],
    })
  } catch (error: any) {
    return res.status(500).json({ success: false, error: error.message })
  }
}

async function scrapeSamGov(limit: number, keywords?: string) {
  const formatDate = (d: Date) => {
    const m = (d.getMonth() + 1).toString().padStart(2, '0')
    const day = d.getDate().toString().padStart(2, '0')
    return `${m}/${day}/${d.getFullYear()}`
  }

  const params = new URLSearchParams({
    api_key: CONFIG.SAM_GOV_API_KEY,
    postedFrom: formatDate(new Date(Date.now() - 30 * 24 * 60 * 60 * 1000)),
    postedTo: formatDate(new Date()),
    ptype: 'o',
    limit: Math.min(limit, 25).toString(),
  })

  if (keywords) {
    params.set('title', keywords)
  }

  const response = await fetch(
    `https://api.sam.gov/opportunities/v2/search?${params}`,
    { headers: { Accept: 'application/json' } }
  )

  if (!response.ok) {
    throw new Error(`SAM.gov API: ${response.status} ${response.statusText}`)
  }

  const data = await response.json()
  const opportunities = data.opportunitiesData || []

  // Transform to our schema
  const tenders = opportunities.map((opp: any) => ({
    external_id: opp.noticeId || opp.solicitationNumber || `sam-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    title: opp.title || 'Untitled',
    description: opp.description || `${opp.type || ''} - ${opp.fullParentPathName || ''}`,
    source_url: opp.uiLink || `https://sam.gov/opp/${opp.noticeId}`,
    publication_date: opp.postedDate || new Date().toISOString(),
    deadline: opp.responseDeadLine || null,
    solicitation_number: opp.solicitationNumber || null,
    type: opp.type || null,
    agency_name: opp.fullParentPathName || null,
    department: opp.departmentName || null,
    naics_codes: opp.naicsCode ? [opp.naicsCode] : null,
    set_aside_code: opp.typeOfSetAsideDescription || null,
    set_aside_description: opp.typeOfSetAsideDescription || null,
    pop_state: opp.placeOfPerformance?.state?.code || null,
    active: true,
    status: 'active',
    source_system: 'sam.gov',
    raw_data: opp,
  }))

  // Upsert to database
  let saved = 0
  let errors: string[] = []

  for (const tender of tenders) {
    const { error } = await supabase
      .from('tenders')
      .upsert(tender, { onConflict: 'external_id' })

    if (error) {
      errors.push(`${tender.external_id}: ${error.message}`)
    } else {
      saved++
    }
  }

  return {
    success: true,
    source: 'sam.gov',
    fetched: opportunities.length,
    saved,
    errors: errors.length > 0 ? errors : undefined,
    message: `Scraped ${saved} tenders from SAM.gov`,
  }
}
