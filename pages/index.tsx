import { useState, useEffect, FormEvent } from 'react'
import Head from 'next/head'

interface Tender {
  id: string
  external_id: string
  title: string
  description: string
  agency_name: string
  solicitation_number: string
  deadline: string
  publication_date: string
  value_estimate: number
  status: string
  source_system: string
  naics_codes: string[]
  set_aside_description: string
  pop_state: string
  source_url: string
}

interface SearchFilters {
  query: string
  source: string
  state: string
  status: string
  naics: string
  sort: string
}

export default function Dashboard() {
  const [tenders, setTenders] = useState<Tender[]>([])
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const [totalCount, setTotalCount] = useState(0)
  const [stats, setStats] = useState({ total: 0, active: 0, sources: 0 })
  const [filters, setFilters] = useState<SearchFilters>({
    query: '',
    source: '',
    state: '',
    status: 'active',
    naics: '',
    sort: 'newest',
  })
  const [selectedTender, setSelectedTender] = useState<Tender | null>(null)

  // Load initial data
  useEffect(() => {
    fetchTenders()
    fetchStats()
  }, [])

  async function fetchStats() {
    try {
      const res = await fetch('/api/tenders?stats=true')
      const data = await res.json()
      if (data.stats) setStats(data.stats)
    } catch {}
  }

  async function fetchTenders(searchFilters?: SearchFilters) {
    setLoading(true)
    setError('')
    try {
      const f = searchFilters || filters
      const params = new URLSearchParams()
      if (f.query) params.set('q', f.query)
      if (f.source) params.set('source', f.source)
      if (f.state) params.set('state', f.state)
      if (f.status) params.set('status', f.status)
      if (f.naics) params.set('naics', f.naics)
      if (f.sort) params.set('sort', f.sort)

      const res = await fetch(`/api/tenders?${params}`)
      const data = await res.json()

      if (!data.success) {
        setError(data.error || 'Search failed')
        return
      }

      setTenders(data.tenders || [])
      setTotalCount(data.total || 0)
    } catch (err: any) {
      setError(err.message)
    } finally {
      setLoading(false)
    }
  }

  function handleSearch(e: FormEvent) {
    e.preventDefault()
    fetchTenders()
  }

  function handleFilterChange(key: keyof SearchFilters, value: string) {
    const newFilters = { ...filters, [key]: value }
    setFilters(newFilters)
    if (key !== 'query') fetchTenders(newFilters)
  }

  function formatDate(dateStr: string) {
    if (!dateStr) return '—'
    return new Date(dateStr).toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      year: 'numeric',
    })
  }

  function formatValue(val: number) {
    if (!val) return '—'
    if (val >= 1_000_000) return `$${(val / 1_000_000).toFixed(1)}M`
    if (val >= 1_000) return `$${(val / 1_000).toFixed(0)}K`
    return `$${val.toFixed(0)}`
  }

  function daysUntil(dateStr: string) {
    if (!dateStr) return null
    const days = Math.ceil(
      (new Date(dateStr).getTime() - Date.now()) / (1000 * 60 * 60 * 24)
    )
    return days
  }

  return (
    <>
      <Head>
        <title>BidHunter — Government Contract Search</title>
        <meta
          name="description"
          content="Search and discover government contracts from SAM.gov, Bonfire, and Florida portals"
        />
      </Head>

      <div className="min-h-screen bg-gray-950 text-gray-100">
        {/* Header */}
        <header className="border-b border-gray-800 bg-gray-900/80 backdrop-blur-sm sticky top-0 z-40">
          <div className="max-w-7xl mx-auto px-4 py-4 flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className="w-8 h-8 bg-blue-600 rounded-lg flex items-center justify-center font-bold text-sm">
                BH
              </div>
              <h1 className="text-xl font-semibold">BidHunter</h1>
            </div>
            <div className="flex items-center gap-4 text-sm text-gray-400">
              <span>{stats.total} tenders</span>
              <span>{stats.active} active</span>
              <span className="w-2 h-2 rounded-full bg-green-500 inline-block"></span>
              <span>Live</span>
            </div>
          </div>
        </header>

        <main className="max-w-7xl mx-auto px-4 py-8">
          {/* Search Bar */}
          <form onSubmit={handleSearch} className="mb-6">
            <div className="flex gap-3">
              <div className="flex-1 relative">
                <input
                  type="text"
                  value={filters.query}
                  onChange={(e) =>
                    setFilters({ ...filters, query: e.target.value })
                  }
                  placeholder="Search contracts... (e.g. 'hydroblasting', 'IT services', 'construction')"
                  className="w-full bg-gray-800 border border-gray-700 rounded-lg px-4 py-3 text-gray-100 placeholder-gray-500 focus:outline-none focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
                />
              </div>
              <button
                type="submit"
                disabled={loading}
                className="bg-blue-600 hover:bg-blue-500 disabled:bg-blue-800 text-white px-6 py-3 rounded-lg font-medium transition-colors"
              >
                {loading ? 'Searching...' : 'Search'}
              </button>
            </div>
          </form>

          {/* Filters */}
          <div className="flex flex-wrap gap-3 mb-8">
            <select
              value={filters.source}
              onChange={(e) => handleFilterChange('source', e.target.value)}
              className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm text-gray-300 focus:outline-none focus:border-blue-500"
            >
              <option value="">All Sources</option>
              <option value="sam.gov">SAM.gov</option>
              <option value="bonfire">Bonfire</option>
              <option value="florida">Florida</option>
            </select>

            <select
              value={filters.status}
              onChange={(e) => handleFilterChange('status', e.target.value)}
              className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm text-gray-300 focus:outline-none focus:border-blue-500"
            >
              <option value="">All Status</option>
              <option value="active">Active</option>
              <option value="closed">Closed</option>
              <option value="awarded">Awarded</option>
            </select>

            <select
              value={filters.state}
              onChange={(e) => handleFilterChange('state', e.target.value)}
              className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm text-gray-300 focus:outline-none focus:border-blue-500"
            >
              <option value="">All States</option>
              <option value="FL">Florida</option>
              <option value="CA">California</option>
              <option value="TX">Texas</option>
              <option value="NY">New York</option>
              <option value="VA">Virginia</option>
              <option value="MD">Maryland</option>
              <option value="DC">DC</option>
            </select>

            <select
              value={filters.sort}
              onChange={(e) => handleFilterChange('sort', e.target.value)}
              className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm text-gray-300 focus:outline-none focus:border-blue-500"
            >
              <option value="newest">Newest First</option>
              <option value="deadline">Deadline Soon</option>
              <option value="value">Highest Value</option>
            </select>

            <input
              type="text"
              value={filters.naics}
              onChange={(e) => handleFilterChange('naics', e.target.value)}
              placeholder="NAICS code"
              className="bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm text-gray-300 placeholder-gray-500 focus:outline-none focus:border-blue-500 w-32"
            />
          </div>

          {/* Error */}
          {error && (
            <div className="bg-red-900/30 border border-red-800 rounded-lg p-4 mb-6 text-red-300">
              {error}
            </div>
          )}

          {/* Results count */}
          <div className="text-sm text-gray-500 mb-4">
            {loading
              ? 'Searching...'
              : `${totalCount} results found`}
          </div>

          {/* Results Grid */}
          <div className="grid gap-4">
            {tenders.map((tender) => {
              const days = daysUntil(tender.deadline)
              const isUrgent = days !== null && days >= 0 && days <= 7

              return (
                <div
                  key={tender.id}
                  onClick={() => setSelectedTender(tender)}
                  className="bg-gray-900 border border-gray-800 rounded-lg p-5 hover:border-gray-600 cursor-pointer transition-colors"
                >
                  <div className="flex items-start justify-between gap-4">
                    <div className="flex-1 min-w-0">
                      <div className="flex items-center gap-2 mb-1">
                        <span className="text-xs px-2 py-0.5 rounded bg-gray-800 text-gray-400">
                          {tender.source_system || 'sam.gov'}
                        </span>
                        {tender.solicitation_number && (
                          <span className="text-xs text-gray-500">
                            {tender.solicitation_number}
                          </span>
                        )}
                        {tender.set_aside_description && (
                          <span className="text-xs px-2 py-0.5 rounded bg-purple-900/40 text-purple-300">
                            {tender.set_aside_description}
                          </span>
                        )}
                      </div>

                      <h3 className="font-medium text-gray-100 mb-1 line-clamp-2">
                        {tender.title}
                      </h3>

                      <p className="text-sm text-gray-400 line-clamp-2 mb-3">
                        {tender.description || 'No description available'}
                      </p>

                      <div className="flex flex-wrap items-center gap-4 text-xs text-gray-500">
                        {tender.agency_name && (
                          <span>{tender.agency_name}</span>
                        )}
                        {tender.pop_state && (
                          <span>{tender.pop_state}</span>
                        )}
                        {tender.naics_codes &&
                          tender.naics_codes.length > 0 && (
                            <span>
                              NAICS:{' '}
                              {Array.isArray(tender.naics_codes)
                                ? tender.naics_codes.join(', ')
                                : tender.naics_codes}
                            </span>
                          )}
                        <span>Posted: {formatDate(tender.publication_date)}</span>
                      </div>
                    </div>

                    <div className="text-right shrink-0">
                      {tender.value_estimate && (
                        <div className="text-lg font-semibold text-green-400 mb-1">
                          {formatValue(tender.value_estimate)}
                        </div>
                      )}
                      {tender.deadline && (
                        <div
                          className={`text-sm ${
                            isUrgent
                              ? 'text-red-400 font-medium'
                              : 'text-gray-400'
                          }`}
                        >
                          {days !== null && days >= 0
                            ? `${days}d left`
                            : days !== null && days < 0
                            ? 'Expired'
                            : ''}
                        </div>
                      )}
                      <div className="text-xs text-gray-500 mt-1">
                        {formatDate(tender.deadline)}
                      </div>
                    </div>
                  </div>
                </div>
              )
            })}

            {!loading && tenders.length === 0 && (
              <div className="text-center py-16 text-gray-500">
                <p className="text-lg mb-2">No tenders found</p>
                <p className="text-sm">
                  Try adjusting your search or filters
                </p>
              </div>
            )}
          </div>
        </main>

        {/* Tender Detail Modal */}
        {selectedTender && (
          <div
            className="fixed inset-0 bg-black/60 backdrop-blur-sm z-50 flex items-center justify-center p-4"
            onClick={() => setSelectedTender(null)}
          >
            <div
              className="bg-gray-900 border border-gray-700 rounded-xl max-w-2xl w-full max-h-[80vh] overflow-y-auto p-6"
              onClick={(e) => e.stopPropagation()}
            >
              <div className="flex items-start justify-between mb-4">
                <div className="flex items-center gap-2">
                  <span className="text-xs px-2 py-0.5 rounded bg-gray-800 text-gray-400">
                    {selectedTender.source_system || 'sam.gov'}
                  </span>
                  <span className="text-xs px-2 py-0.5 rounded bg-blue-900/40 text-blue-300">
                    {selectedTender.status}
                  </span>
                </div>
                <button
                  onClick={() => setSelectedTender(null)}
                  className="text-gray-500 hover:text-gray-300 text-2xl leading-none"
                >
                  x
                </button>
              </div>

              <h2 className="text-xl font-semibold mb-2">
                {selectedTender.title}
              </h2>

              {selectedTender.solicitation_number && (
                <p className="text-sm text-gray-400 mb-4">
                  Solicitation: {selectedTender.solicitation_number}
                </p>
              )}

              <div className="grid grid-cols-2 gap-4 mb-6 text-sm">
                <div>
                  <span className="text-gray-500">Agency</span>
                  <p className="text-gray-200">
                    {selectedTender.agency_name || '—'}
                  </p>
                </div>
                <div>
                  <span className="text-gray-500">Value</span>
                  <p className="text-green-400 font-medium">
                    {formatValue(selectedTender.value_estimate)}
                  </p>
                </div>
                <div>
                  <span className="text-gray-500">Posted</span>
                  <p className="text-gray-200">
                    {formatDate(selectedTender.publication_date)}
                  </p>
                </div>
                <div>
                  <span className="text-gray-500">Deadline</span>
                  <p className="text-gray-200">
                    {formatDate(selectedTender.deadline)}
                  </p>
                </div>
                <div>
                  <span className="text-gray-500">Location</span>
                  <p className="text-gray-200">
                    {selectedTender.pop_state || '—'}
                  </p>
                </div>
                <div>
                  <span className="text-gray-500">Set-Aside</span>
                  <p className="text-gray-200">
                    {selectedTender.set_aside_description || 'None'}
                  </p>
                </div>
              </div>

              <div className="mb-6">
                <h3 className="text-sm text-gray-500 mb-2">Description</h3>
                <p className="text-gray-300 text-sm whitespace-pre-wrap">
                  {selectedTender.description || 'No description available'}
                </p>
              </div>

              {selectedTender.naics_codes &&
                selectedTender.naics_codes.length > 0 && (
                  <div className="mb-6">
                    <h3 className="text-sm text-gray-500 mb-2">NAICS Codes</h3>
                    <div className="flex flex-wrap gap-2">
                      {(Array.isArray(selectedTender.naics_codes)
                        ? selectedTender.naics_codes
                        : [selectedTender.naics_codes]
                      ).map((code: string, i: number) => (
                        <span
                          key={i}
                          className="text-xs px-2 py-1 rounded bg-gray-800 text-gray-300"
                        >
                          {code}
                        </span>
                      ))}
                    </div>
                  </div>
                )}

              <div className="flex gap-3">
                {selectedTender.source_url && (
                  <a
                    href={selectedTender.source_url}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="bg-blue-600 hover:bg-blue-500 text-white px-4 py-2 rounded-lg text-sm font-medium transition-colors"
                  >
                    View on {selectedTender.source_system || 'SAM.gov'}
                  </a>
                )}
                <button
                  onClick={() => setSelectedTender(null)}
                  className="bg-gray-800 hover:bg-gray-700 text-gray-300 px-4 py-2 rounded-lg text-sm transition-colors"
                >
                  Close
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
    </>
  )
}
