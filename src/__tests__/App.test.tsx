import { describe, it, expect } from 'vitest'
import { render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import App from '../App'

describe('App', () => {
  it('renders BidHunter branding', () => {
    render(<MemoryRouter><App /></MemoryRouter>)
    expect(screen.getByText('BidHunter')).toBeInTheDocument()
    expect(screen.getByText('BH')).toBeInTheDocument()
  })

  it('renders sidebar navigation links', () => {
    render(<MemoryRouter><App /></MemoryRouter>)
    expect(screen.getByText('Dashboard')).toBeInTheDocument()
    expect(screen.getByText('Profile')).toBeInTheDocument()
    expect(screen.getByText('Admin')).toBeInTheDocument()
  })

  it('renders version footer', () => {
    render(<MemoryRouter><App /></MemoryRouter>)
    expect(screen.getByText('BidHunter PoC v1.0')).toBeInTheDocument()
  })

  it('renders Dashboard by default on /', () => {
    render(<MemoryRouter initialEntries={['/']}><App /></MemoryRouter>)
    expect(screen.getByText('Contract Search')).toBeInTheDocument()
  })

  it('renders Profile page on /profile', () => {
    render(<MemoryRouter initialEntries={['/profile']}><App /></MemoryRouter>)
    expect(screen.getByText('Company Profile')).toBeInTheDocument()
  })

  it('renders Admin page on /admin', () => {
    render(<MemoryRouter initialEntries={['/admin']}><App /></MemoryRouter>)
    expect(screen.getByText('Scraper Admin')).toBeInTheDocument()
  })
})
