import { useState } from 'react'

export default function Admin() {
  const [scrapeResult, setScrapeResult] = useState<any>(null)
  const [loading, setLoading] = useState(false)

  async function runScraper(source: string) {
    setLoading(true)
    setScrapeResult(null)
    try {
      const res = await fetch(`/api/scrape/${source}?limit=10`)
      const data = await res.json()
      setScrapeResult(data)
    } catch (err: any) {
      setScrapeResult({ error: err.message })
    } finally {
      setLoading(false)
    }
  }

  const scrapers = [
    { id: 'sam-gov', name: 'SAM.gov', desc: 'Federal contracts API', status: 'operational' },
    { id: 'florida', name: 'Florida Portals', desc: 'FDOT, Miami-Dade, Broward', status: 'operational' },
  ]

  return (
    <div className="p-6 max-w-4xl">
      <h1 className="text-2xl font-semibold mb-6">Scraper Admin</h1>

      {/* Scrapers */}
      <div className="grid gap-4 mb-6">
        {scrapers.map((s) => (
          <div key={s.id} className="bg-gray-900 border border-gray-800 rounded-lg p-5">
            <div className="flex items-center justify-between">
              <div>
                <h3 className="font-medium text-gray-200">{s.name}</h3>
                <p className="text-sm text-gray-500">{s.desc}</p>
              </div>
              <div className="flex items-center gap-3">
                <span className="text-xs px-2 py-1 rounded bg-green-900/30 text-green-400">{s.status}</span>
                <button
                  onClick={() => runScraper(s.id)}
                  disabled={loading}
                  className="bg-blue-600 hover:bg-blue-500 disabled:bg-blue-800 text-white px-4 py-2 rounded-lg text-sm font-medium transition-colors"
                >
                  {loading ? 'Running...' : 'Run Now'}
                </button>
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Result */}
      {scrapeResult && (
        <div className="bg-gray-900 border border-gray-800 rounded-lg p-5">
          <h3 className="font-medium mb-3">Scrape Result</h3>
          <pre className="text-xs text-gray-400 bg-gray-800 p-4 rounded overflow-auto max-h-96">
            {JSON.stringify(scrapeResult, null, 2)}
          </pre>
        </div>
      )}
    </div>
  )
}
