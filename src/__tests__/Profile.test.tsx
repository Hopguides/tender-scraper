import { describe, it, expect } from 'vitest'
import { render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import Profile from '../pages/Profile'

describe('Profile', () => {
  it('renders company profile heading', () => {
    render(<MemoryRouter><Profile /></MemoryRouter>)
    expect(screen.getByText('Company Profile')).toBeInTheDocument()
  })

  it('shows Clean Sweep Hydroblasting demo company', () => {
    render(<MemoryRouter><Profile /></MemoryRouter>)
    expect(screen.getByDisplayValue('Clean Sweep Hydroblasting')).toBeInTheDocument()
  })

  it('shows NAICS codes', () => {
    render(<MemoryRouter><Profile /></MemoryRouter>)
    expect(screen.getAllByText('NAICS 238320').length).toBeGreaterThan(0)
    expect(screen.getByText('NAICS 237310')).toBeInTheDocument()
  })

  it('shows capabilities', () => {
    render(<MemoryRouter><Profile /></MemoryRouter>)
    expect(screen.getByText('Hydroblasting')).toBeInTheDocument()
    expect(screen.getByText('Surface Preparation')).toBeInTheDocument()
    expect(screen.getByText('Marine Hull Cleaning')).toBeInTheDocument()
  })

  it('shows certifications', () => {
    render(<MemoryRouter><Profile /></MemoryRouter>)
    expect(screen.getByText('Small Business Enterprise (SBE)')).toBeInTheDocument()
    expect(screen.getByText('SSPC QP1 Certified')).toBeInTheDocument()
  })

  it('renders company info fields', () => {
    render(<MemoryRouter><Profile /></MemoryRouter>)
    expect(screen.getByDisplayValue('bids@cleansweephydro.com')).toBeInTheDocument()
    expect(screen.getByDisplayValue('ABC12')).toBeInTheDocument()
  })
})
