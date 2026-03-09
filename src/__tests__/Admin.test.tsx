import { describe, it, expect, vi } from 'vitest'
import { render, screen, fireEvent, waitFor } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import Admin from '../pages/Admin'

describe('Admin', () => {
  it('renders scraper admin heading', () => {
    render(<MemoryRouter><Admin /></MemoryRouter>)
    expect(screen.getByText('Scraper Admin')).toBeInTheDocument()
  })

  it('shows SAM.gov scraper card', () => {
    render(<MemoryRouter><Admin /></MemoryRouter>)
    expect(screen.getByText('SAM.gov')).toBeInTheDocument()
    expect(screen.getByText('Federal contracts API')).toBeInTheDocument()
  })

  it('shows Florida scraper card', () => {
    render(<MemoryRouter><Admin /></MemoryRouter>)
    expect(screen.getByText('Florida Portals')).toBeInTheDocument()
    expect(screen.getByText('FDOT, Miami-Dade, Broward')).toBeInTheDocument()
  })

  it('has run buttons for each scraper', () => {
    render(<MemoryRouter><Admin /></MemoryRouter>)
    const runButtons = screen.getAllByText('Run Now')
    expect(runButtons).toHaveLength(2)
  })

  it('shows scrape result after clicking Run Now', async () => {
    vi.spyOn(global, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({ success: true, source: 'sam.gov', fetched: 5, saved: 5 }),
    } as Response)

    render(<MemoryRouter><Admin /></MemoryRouter>)
    fireEvent.click(screen.getAllByText('Run Now')[0])

    await waitFor(() => {
      expect(screen.getByText('Scrape Result')).toBeInTheDocument()
    })
  })
})
