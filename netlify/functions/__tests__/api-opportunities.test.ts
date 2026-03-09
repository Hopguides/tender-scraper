import { describe, it, expect } from 'vitest'

// Test the seed data filtering logic directly (extracted from the function)
const SEED_TENDERS = [
  {
    id: '1', external_id: 'W912EP25Q0045', title: 'Hydroblasting and Surface Preparation Services - Jacksonville District',
    description: 'USACE requires hydroblasting and surface preparation services for lock and dam structures in central Florida.',
    agency_name: 'DEPT OF THE ARMY', solicitation_number: 'W912EP-25-Q-0045',
    deadline: '2026-04-15T17:00:00Z', publication_date: '2026-03-01T12:00:00Z', value_estimate: 750000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/W912EP25Q0045',
    naics_codes: ['238320'], set_aside_description: 'Small Business Set-Aside', pop_state: 'FL', type: 'Solicitation',
  },
  {
    id: '2', external_id: 'N6247326R0012', title: 'Marine Vessel Hull Cleaning and Underwater Ship Husbandry',
    description: 'Naval Station Mayport hull cleaning services',
    agency_name: 'DEPT OF THE NAVY', solicitation_number: 'N62473-26-R-0012',
    deadline: '2026-03-28T14:00:00Z', publication_date: '2026-02-20T09:00:00Z', value_estimate: 1200000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/N6247326R0012',
    naics_codes: ['488390'], set_aside_description: null, pop_state: 'FL', type: 'Solicitation',
  },
  {
    id: '3', external_id: 'GS-11P-26-MKC-0034', title: 'IT Infrastructure Cloud Migration Services',
    description: 'Cloud migration and modernization',
    agency_name: 'GSA', solicitation_number: 'GS-11P-26-MKC-0034',
    deadline: '2026-05-01T17:00:00Z', publication_date: '2026-02-28T15:00:00Z', value_estimate: 15000000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/test',
    naics_codes: ['541512'], set_aside_description: null, pop_state: 'DC', type: 'Presolicitation',
  },
  {
    id: '4', external_id: 'BNF-FL-2026-0142', title: 'Water Treatment Plant Chemical Supply',
    description: 'City of Orlando water treatment chemicals',
    agency_name: 'City of Orlando', solicitation_number: 'BNF-FL-2026-0142',
    deadline: '2026-03-30T17:00:00Z', publication_date: '2026-03-01T08:00:00Z', value_estimate: 920000,
    status: 'active', active: true, source_system: 'bonfire', source_url: 'https://orlando.gobonfire.com',
    naics_codes: ['325998'], set_aside_description: null, pop_state: 'FL', type: 'Invitation for Bid',
  },
]

function filterTenders(params: Record<string, string | null>) {
  let results = [...SEED_TENDERS]
  const { q, source, state, status, naics, sort } = params

  if (q) {
    const query = q.toLowerCase()
    results = results.filter(t =>
      t.title.toLowerCase().includes(query) ||
      t.description.toLowerCase().includes(query) ||
      (t.agency_name || '').toLowerCase().includes(query)
    )
  }
  if (source) results = results.filter(t => t.source_system === source)
  if (state) results = results.filter(t => t.pop_state === state)
  if (status === 'active') results = results.filter(t => t.active)
  else if (status) results = results.filter(t => t.status === status)
  if (naics) results = results.filter(t => t.naics_codes?.some(c => c.includes(naics)))

  switch (sort) {
    case 'deadline':
      results.sort((a, b) => new Date(a.deadline).getTime() - new Date(b.deadline).getTime())
      break
    case 'value':
      results.sort((a, b) => (b.value_estimate || 0) - (a.value_estimate || 0))
      break
    default:
      results.sort((a, b) => new Date(b.publication_date).getTime() - new Date(a.publication_date).getTime())
      break
  }
  return results
}

describe('API Opportunities - filterTenders', () => {
  it('returns all tenders with no filters', () => {
    const result = filterTenders({ q: null, source: null, state: null, status: null, naics: null, sort: null })
    expect(result).toHaveLength(4)
  })

  it('filters by text query - hydroblasting', () => {
    const result = filterTenders({ q: 'hydroblasting', source: null, state: null, status: null, naics: null, sort: null })
    expect(result).toHaveLength(1)
    expect(result[0].title).toContain('Hydroblasting')
  })

  it('filters by text query - hull cleaning', () => {
    const result = filterTenders({ q: 'hull cleaning', source: null, state: null, status: null, naics: null, sort: null })
    expect(result).toHaveLength(1)
    expect(result[0].title).toContain('Marine Vessel')
  })

  it('filters by source - sam.gov', () => {
    const result = filterTenders({ q: null, source: 'sam.gov', state: null, status: null, naics: null, sort: null })
    expect(result).toHaveLength(3)
    expect(result.every(t => t.source_system === 'sam.gov')).toBe(true)
  })

  it('filters by source - bonfire', () => {
    const result = filterTenders({ q: null, source: 'bonfire', state: null, status: null, naics: null, sort: null })
    expect(result).toHaveLength(1)
    expect(result[0].source_system).toBe('bonfire')
  })

  it('filters by state - FL', () => {
    const result = filterTenders({ q: null, source: null, state: 'FL', status: null, naics: null, sort: null })
    expect(result).toHaveLength(3)
    expect(result.every(t => t.pop_state === 'FL')).toBe(true)
  })

  it('filters by state - DC', () => {
    const result = filterTenders({ q: null, source: null, state: 'DC', status: null, naics: null, sort: null })
    expect(result).toHaveLength(1)
    expect(result[0].pop_state).toBe('DC')
  })

  it('filters by NAICS code', () => {
    const result = filterTenders({ q: null, source: null, state: null, status: null, naics: '238320', sort: null })
    expect(result).toHaveLength(1)
    expect(result[0].naics_codes).toContain('238320')
  })

  it('filters by active status', () => {
    const result = filterTenders({ q: null, source: null, state: null, status: 'active', naics: null, sort: null })
    expect(result).toHaveLength(4)
  })

  it('sorts by value descending', () => {
    const result = filterTenders({ q: null, source: null, state: null, status: null, naics: null, sort: 'value' })
    expect(result[0].value_estimate).toBe(15000000)
    expect(result[result.length - 1].value_estimate).toBe(750000)
  })

  it('sorts by deadline ascending', () => {
    const result = filterTenders({ q: null, source: null, state: null, status: null, naics: null, sort: 'deadline' })
    const deadlines = result.map(t => new Date(t.deadline).getTime())
    for (let i = 1; i < deadlines.length; i++) {
      expect(deadlines[i]).toBeGreaterThanOrEqual(deadlines[i - 1])
    }
  })

  it('sorts by newest (publication_date) by default', () => {
    const result = filterTenders({ q: null, source: null, state: null, status: null, naics: null, sort: 'newest' })
    const dates = result.map(t => new Date(t.publication_date).getTime())
    for (let i = 1; i < dates.length; i++) {
      expect(dates[i]).toBeLessThanOrEqual(dates[i - 1])
    }
  })

  it('combines filters: FL + sam.gov', () => {
    const result = filterTenders({ q: null, source: 'sam.gov', state: 'FL', status: null, naics: null, sort: null })
    expect(result).toHaveLength(2)
    expect(result.every(t => t.pop_state === 'FL' && t.source_system === 'sam.gov')).toBe(true)
  })

  it('combines filters: query + state', () => {
    const result = filterTenders({ q: 'army', source: null, state: 'FL', status: null, naics: null, sort: null })
    expect(result).toHaveLength(1)
    expect(result[0].agency_name).toContain('ARMY')
  })

  it('returns empty for non-matching query', () => {
    const result = filterTenders({ q: 'xyz-nonexistent-999', source: null, state: null, status: null, naics: null, sort: null })
    expect(result).toHaveLength(0)
  })
})
