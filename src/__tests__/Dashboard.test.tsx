import { describe, it, expect, vi, beforeEach } from 'vitest'
import { render, screen, fireEvent, waitFor } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import Dashboard from '../pages/Dashboard'

const mockTenders = [
  {
    id: '1', external_id: 'W912EP25Q0045',
    title: 'Hydroblasting and Surface Preparation Services',
    description: 'USACE Jacksonville District requires hydroblasting services',
    agency_name: 'U.S. Army Corps of Engineers', solicitation_number: 'W912EP-25-Q-0045',
    deadline: '2026-04-15T17:00:00Z', publication_date: '2026-03-01T12:00:00Z',
    value_estimate: 750000, status: 'active', source_system: 'sam.gov',
    naics_codes: ['238320'], set_aside_description: 'Small Business Set-Aside',
    pop_state: 'FL', source_url: 'https://sam.gov/opp/test', type: 'Solicitation',
  },
  {
    id: '2', external_id: 'N6247326R0012',
    title: 'Marine Vessel Hull Cleaning',
    description: 'Naval Station Mayport hull cleaning services',
    agency_name: 'Naval Sea Systems Command', solicitation_number: 'N62473-26-R-0012',
    deadline: '2026-03-28T14:00:00Z', publication_date: '2026-02-20T09:00:00Z',
    value_estimate: 1200000, status: 'active', source_system: 'sam.gov',
    naics_codes: ['488390'], set_aside_description: null,
    pop_state: 'FL', source_url: 'https://sam.gov/opp/test2', type: 'Solicitation',
  },
]

function mockFetchWith(data: any) {
  return vi.spyOn(global, 'fetch').mockResolvedValue({
    ok: true, json: async () => data,
  } as Response)
}

beforeEach(() => {
  vi.restoreAllMocks()
})

function renderDashboard() {
  return render(<MemoryRouter><Dashboard /></MemoryRouter>)
}

describe('Dashboard', () => {
  it('renders search bar and heading', async () => {
    mockFetchWith({ success: true, tenders: [], total: 0, stats: { total: 0, active: 0, sources: 0 } })
    renderDashboard()
    expect(screen.getByText('Contract Search')).toBeInTheDocument()
    expect(screen.getByPlaceholderText(/Search contracts/)).toBeInTheDocument()
  })

  it('renders search button after load', async () => {
    mockFetchWith({ success: true, tenders: [], total: 0 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByRole('button', { name: /search/i })).toBeInTheDocument()
    })
  })

  it('renders filter dropdowns', async () => {
    mockFetchWith({ success: true, tenders: [], total: 0 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('All Sources')).toBeInTheDocument()
    })
    expect(screen.getByText('All States')).toBeInTheDocument()
    expect(screen.getByText('Newest First')).toBeInTheDocument()
  })

  it('displays tenders after fetch', async () => {
    mockFetchWith({ success: true, tenders: mockTenders, total: 2 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('Hydroblasting and Surface Preparation Services')).toBeInTheDocument()
      expect(screen.getByText('Marine Vessel Hull Cleaning')).toBeInTheDocument()
    })
  })

  it('displays tender value formatted', async () => {
    mockFetchWith({ success: true, tenders: mockTenders, total: 2 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('$750K')).toBeInTheDocument()
      expect(screen.getByText('$1.2M')).toBeInTheDocument()
    })
  })

  it('displays agency name and source', async () => {
    mockFetchWith({ success: true, tenders: mockTenders, total: 2 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('U.S. Army Corps of Engineers')).toBeInTheDocument()
      expect(screen.getAllByText('sam.gov').length).toBeGreaterThan(0)
    })
  })

  it('shows NAICS codes on tender cards', async () => {
    mockFetchWith({ success: true, tenders: mockTenders, total: 2 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('NAICS: 238320')).toBeInTheDocument()
    })
  })

  it('shows set-aside badges', async () => {
    mockFetchWith({ success: true, tenders: mockTenders, total: 2 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('Small Business Set-Aside')).toBeInTheDocument()
    })
  })

  it('shows empty state when no tenders', async () => {
    mockFetchWith({ success: true, tenders: [], total: 0 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('No tenders found')).toBeInTheDocument()
    })
  })

  it('shows error state on fetch failure', async () => {
    vi.spyOn(global, 'fetch').mockRejectedValue(new Error('Network error'))
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('Network error')).toBeInTheDocument()
    })
  })

  it('opens detail modal on tender click', async () => {
    mockFetchWith({ success: true, tenders: mockTenders, total: 2 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('Hydroblasting and Surface Preparation Services')).toBeInTheDocument()
    })

    fireEvent.click(screen.getByText('Hydroblasting and Surface Preparation Services'))
    await waitFor(() => {
      expect(screen.getByText('Description')).toBeInTheDocument()
      expect(screen.getByText(/View on/)).toBeInTheDocument()
    })
  })

  it('calls fetch with correct query params on search', async () => {
    const fetchSpy = mockFetchWith({ success: true, tenders: [], total: 0 })
    renderDashboard()

    await waitFor(() => {
      expect(screen.getByRole('button', { name: /search/i })).toBeInTheDocument()
    })

    const searchInput = screen.getByPlaceholderText(/Search contracts/)
    fireEvent.change(searchInput, { target: { value: 'hydroblasting' } })
    fireEvent.click(screen.getByRole('button', { name: /search/i }))

    await waitFor(() => {
      const calls = fetchSpy.mock.calls.map(c => c[0] as string)
      const searchCall = calls.find(c => c.includes('q=hydroblasting'))
      expect(searchCall).toBeDefined()
    })
  })

  it('shows total results count', async () => {
    mockFetchWith({ success: true, tenders: mockTenders, total: 2 })
    renderDashboard()
    await waitFor(() => {
      expect(screen.getByText('2 results found')).toBeInTheDocument()
    })
  })
})
