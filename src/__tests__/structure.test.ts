import { describe, it, expect } from 'vitest'
import { existsSync, readFileSync } from 'fs'
import { resolve } from 'path'

const root = resolve(__dirname, '../..')

describe('Project Structure', () => {
  it('has netlify.toml config', () => {
    expect(existsSync(resolve(root, 'netlify.toml'))).toBe(true)
  })

  it('netlify.toml has correct build command', () => {
    const toml = readFileSync(resolve(root, 'netlify.toml'), 'utf-8')
    expect(toml).toContain('command = "npm run build"')
    expect(toml).toContain('publish = "dist"')
  })

  it('netlify.toml has functions directory', () => {
    const toml = readFileSync(resolve(root, 'netlify.toml'), 'utf-8')
    expect(toml).toContain('directory = "netlify/functions"')
  })

  it('netlify.toml has API redirects', () => {
    const toml = readFileSync(resolve(root, 'netlify.toml'), 'utf-8')
    expect(toml).toContain('from = "/api/*"')
  })

  it('has index.html entry point', () => {
    expect(existsSync(resolve(root, 'index.html'))).toBe(true)
  })

  it('index.html references src/main.tsx', () => {
    const html = readFileSync(resolve(root, 'index.html'), 'utf-8')
    expect(html).toContain('src/main.tsx')
  })

  it('has vite.config.ts', () => {
    expect(existsSync(resolve(root, 'vite.config.ts'))).toBe(true)
  })

  // Frontend pages
  it('has Dashboard page', () => {
    expect(existsSync(resolve(root, 'src/pages/Dashboard.tsx'))).toBe(true)
  })

  it('has Profile page', () => {
    expect(existsSync(resolve(root, 'src/pages/Profile.tsx'))).toBe(true)
  })

  it('has Admin page', () => {
    expect(existsSync(resolve(root, 'src/pages/Admin.tsx'))).toBe(true)
  })

  it('has App.tsx with routing', () => {
    const app = readFileSync(resolve(root, 'src/App.tsx'), 'utf-8')
    expect(app).toContain('Routes')
    expect(app).toContain('Dashboard')
    expect(app).toContain('Profile')
    expect(app).toContain('Admin')
  })

  // Netlify functions
  it('has api-opportunities function', () => {
    expect(existsSync(resolve(root, 'netlify/functions/api-opportunities.mts'))).toBe(true)
  })

  it('has scrape-sam-gov function', () => {
    expect(existsSync(resolve(root, 'netlify/functions/scrape-sam-gov.mts'))).toBe(true)
  })

  it('has scrape-florida function', () => {
    expect(existsSync(resolve(root, 'netlify/functions/scrape-florida.mts'))).toBe(true)
  })

  it('has scrape-scheduled function', () => {
    expect(existsSync(resolve(root, 'netlify/functions/scrape-scheduled.mts'))).toBe(true)
  })

  // Functions have correct exports
  it('api-opportunities has Config export with /api/opportunities path', () => {
    const fn = readFileSync(resolve(root, 'netlify/functions/api-opportunities.mts'), 'utf-8')
    expect(fn).toContain('path: "/api/opportunities"')
    expect(fn).toContain('export const config')
    expect(fn).toContain('export default')
  })

  it('scrape-sam-gov has Config export with /api/scrape/sam-gov path', () => {
    const fn = readFileSync(resolve(root, 'netlify/functions/scrape-sam-gov.mts'), 'utf-8')
    expect(fn).toContain('path: "/api/scrape/sam-gov"')
    expect(fn).toContain('sam.gov')
    expect(fn).toContain('SAM_GOV_API_KEY')
  })

  it('scrape-florida has Config export with /api/scrape/florida path', () => {
    const fn = readFileSync(resolve(root, 'netlify/functions/scrape-florida.mts'), 'utf-8')
    expect(fn).toContain('path: "/api/scrape/florida"')
    expect(fn).toContain('fdot')
    expect(fn).toContain('miami-dade')
  })

  it('scrape-scheduled has CRON schedule config', () => {
    const fn = readFileSync(resolve(root, 'netlify/functions/scrape-scheduled.mts'), 'utf-8')
    expect(fn).toContain('schedule: "0 6 * * *"')
  })

  // DB integration
  it('functions use @netlify/neon for DB', () => {
    const fn = readFileSync(resolve(root, 'netlify/functions/api-opportunities.mts'), 'utf-8')
    expect(fn).toContain('@netlify/neon')
    expect(fn).toContain('neon()')
  })

  // Schema exists
  it('has DB schema file', () => {
    expect(existsSync(resolve(root, 'schema_migrations/full_bidhunter_schema.sql'))).toBe(true)
  })

  // Package.json
  it('package.json has vite scripts (not next)', () => {
    const pkg = JSON.parse(readFileSync(resolve(root, 'package.json'), 'utf-8'))
    expect(pkg.scripts.dev).toBe('vite')
    expect(pkg.scripts.build).toBe('vite build')
    expect(pkg.scripts.dev).not.toContain('next')
  })

  it('package.json has @netlify/neon dependency', () => {
    const pkg = JSON.parse(readFileSync(resolve(root, 'package.json'), 'utf-8'))
    expect(pkg.dependencies['@netlify/neon']).toBeDefined()
  })

  it('package.json has @netlify/functions dependency', () => {
    const pkg = JSON.parse(readFileSync(resolve(root, 'package.json'), 'utf-8'))
    expect(pkg.dependencies['@netlify/functions']).toBeDefined()
  })
})
