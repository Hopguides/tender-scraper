import type { Context, Config } from "@netlify/functions";

// Seed data for demo/fallback when DB is not available
const SEED_TENDERS = [
  {
    id: '1', external_id: 'W912EP25Q0045', title: 'Hydroblasting and Surface Preparation Services - Jacksonville District',
    description: 'The U.S. Army Corps of Engineers, Jacksonville District requires hydroblasting and surface preparation services for lock and dam structures in central Florida. Work includes removal of existing coatings, corrosion treatment, and surface preparation to SSPC-SP10 near-white blast standard. Contractor must have experience with industrial waterblasting equipment rated at 20,000+ PSI.',
    agency_name: 'DEPT OF THE ARMY -- U.S. Army Corps of Engineers', solicitation_number: 'W912EP-25-Q-0045',
    deadline: '2026-04-15T17:00:00Z', publication_date: '2026-03-01T12:00:00Z', value_estimate: 750000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/W912EP25Q0045',
    naics_codes: ['238320'], set_aside_description: 'Small Business Set-Aside', pop_state: 'FL', type: 'Combined Synopsis/Solicitation',
  },
  {
    id: '2', external_id: 'N6247326R0012', title: 'Marine Vessel Hull Cleaning and Underwater Ship Husbandry',
    description: 'Naval Surface Warfare Center requires underwater hull cleaning, propeller polishing, and marine growth removal services at Naval Station Mayport, FL. Services include waterjet cleaning of hulls, zinc anode replacement, and underwater inspections using ROVs.',
    agency_name: 'DEPT OF THE NAVY -- Naval Sea Systems Command', solicitation_number: 'N62473-26-R-0012',
    deadline: '2026-03-28T14:00:00Z', publication_date: '2026-02-20T09:00:00Z', value_estimate: 1200000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/N6247326R0012',
    naics_codes: ['488390'], set_aside_description: null, pop_state: 'FL', type: 'Solicitation',
  },
  {
    id: '3', external_id: 'SPE4A726Q0089', title: 'Industrial Coating and Painting Services - Fuel Storage Tanks',
    description: 'Defense Logistics Agency seeks qualified contractors for industrial coating removal and repainting of above-ground fuel storage tanks at Defense Fuel Support Point, Tampa FL. Work includes abrasive blasting, lead paint abatement, application of epoxy primer and polyurethane topcoat per UFGS specs.',
    agency_name: 'DEPT OF DEFENSE -- Defense Logistics Agency', solicitation_number: 'SPE4A7-26-Q-0089',
    deadline: '2026-04-10T16:00:00Z', publication_date: '2026-03-05T08:00:00Z', value_estimate: 2500000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/SPE4A726Q0089',
    naics_codes: ['238320', '562910'], set_aside_description: 'Service-Disabled Veteran-Owned Small Business', pop_state: 'FL', type: 'Combined Synopsis/Solicitation',
  },
  {
    id: '4', external_id: 'GS-11P-26-MKC-0034', title: 'Janitorial and Custodial Services - Federal Courthouse Miami',
    description: 'General Services Administration requires janitorial and custodial services for the Wilkie D. Ferguson Jr. U.S. Courthouse in Miami, FL. Full-service cleaning including floors, restrooms, windows, and common areas.',
    agency_name: 'GENERAL SERVICES ADMINISTRATION -- Public Buildings Service', solicitation_number: 'GS-11P-26-MKC-0034',
    deadline: '2026-04-20T12:00:00Z', publication_date: '2026-03-03T10:00:00Z', value_estimate: 3800000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/GS11P26MKC0034',
    naics_codes: ['561720'], set_aside_description: '8(a) Set-Aside', pop_state: 'FL', type: 'Solicitation',
  },
  {
    id: '5', external_id: '70CMSD26Q00000015', title: 'IT Infrastructure Modernization and Cloud Migration Services',
    description: 'DHS USCIS requires IT modernization services including migration of legacy systems to AWS GovCloud, implementation of zero-trust architecture, and DevSecOps pipeline development.',
    agency_name: 'DEPT OF HOMELAND SECURITY -- USCIS', solicitation_number: '70CMSD-26-Q-00000015',
    deadline: '2026-05-01T17:00:00Z', publication_date: '2026-02-28T15:00:00Z', value_estimate: 15000000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/70CMSD26Q00000015',
    naics_codes: ['541512', '541519'], set_aside_description: null, pop_state: 'DC', type: 'Presolicitation',
  },
  {
    id: '6', external_id: 'FA432126B0007', title: 'Runway and Taxiway Pavement Repair - Patrick Space Force Base',
    description: 'Air Force seeks contractors for concrete and asphalt pavement repair on runways, taxiways, and aprons at Patrick SFB, FL. Includes slab replacement, joint sealing, crack repair, and FOD prevention.',
    agency_name: 'DEPT OF THE AIR FORCE -- AFIMSC', solicitation_number: 'FA4321-26-B-0007',
    deadline: '2026-04-05T16:00:00Z', publication_date: '2026-02-25T11:00:00Z', value_estimate: 4200000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/FA432126B0007',
    naics_codes: ['237310'], set_aside_description: 'Small Business Set-Aside', pop_state: 'FL', type: 'Combined Synopsis/Solicitation',
  },
  {
    id: '7', external_id: 'BNF-FL-2026-0142', title: 'Water Treatment Plant Chemical Supply - City of Orlando',
    description: 'City of Orlando Utilities Commission soliciting bids for annual supply of water treatment chemicals including sodium hypochlorite, liquid aluminum sulfate, sodium hydroxide, and fluorosilicic acid.',
    agency_name: 'City of Orlando -- Utilities Commission', solicitation_number: 'BNF-FL-2026-0142',
    deadline: '2026-03-30T17:00:00Z', publication_date: '2026-03-01T08:00:00Z', value_estimate: 920000,
    status: 'active', active: true, source_system: 'bonfire', source_url: 'https://orlando.gobonfire.com/portal/solicitations',
    naics_codes: ['325998'], set_aside_description: null, pop_state: 'FL', type: 'Invitation for Bid',
  },
  {
    id: '8', external_id: 'BNF-FL-2026-0158', title: 'Stormwater Pipe Rehabilitation and Lining Services - Broward County',
    description: 'Broward County seeks qualified contractors for CIPP lining, slip lining, and pipe bursting for stormwater infrastructure rehabilitation. Approximately 15,000 linear feet of pipe ranging from 8-inch to 48-inch diameter.',
    agency_name: 'Broward County -- Water and Wastewater Services', solicitation_number: 'BNF-FL-2026-0158',
    deadline: '2026-04-12T14:00:00Z', publication_date: '2026-03-04T10:00:00Z', value_estimate: 3100000,
    status: 'active', active: true, source_system: 'bonfire', source_url: 'https://broward.gobonfire.com/portal/solicitations',
    naics_codes: ['237110'], set_aside_description: null, pop_state: 'FL', type: 'Request for Proposal',
  },
  {
    id: '9', external_id: 'W912HN26C0018', title: 'Underwater Concrete Repair and Structural Assessment - Port Canaveral',
    description: 'USACE Jacksonville District requires underwater concrete repair, pile jacketing, and structural assessment services for waterfront facilities at Port Canaveral. Work includes cathodic protection system installation, crack injection, and fiber-reinforced polymer wrapping.',
    agency_name: 'DEPT OF THE ARMY -- U.S. Army Corps of Engineers', solicitation_number: 'W912HN-26-C-0018',
    deadline: '2026-04-18T16:00:00Z', publication_date: '2026-03-06T12:00:00Z', value_estimate: 5600000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/W912HN26C0018',
    naics_codes: ['237990', '238190'], set_aside_description: 'Small Business Set-Aside', pop_state: 'FL', type: 'Solicitation',
  },
  {
    id: '10', external_id: 'VA248-26-Q-0067', title: 'Medical Equipment Maintenance and Calibration Services',
    description: 'VA Orlando Medical Center requires biomedical equipment maintenance, repair, and calibration services. Covers diagnostic imaging, patient monitoring, laboratory equipment, and surgical instruments.',
    agency_name: 'DEPT OF VETERANS AFFAIRS -- VA Medical Center Orlando', solicitation_number: 'VA248-26-Q-0067',
    deadline: '2026-03-25T12:00:00Z', publication_date: '2026-02-22T14:00:00Z', value_estimate: 1800000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/VA24826Q0067',
    naics_codes: ['811210'], set_aside_description: 'Service-Disabled Veteran-Owned Small Business', pop_state: 'FL', type: 'Combined Synopsis/Solicitation',
  },
  {
    id: '11', external_id: 'N6945026R0005', title: 'Pier and Wharf Rehabilitation - Naval Station Pensacola',
    description: 'NAVFAC Southeast requires rehabilitation of Pier 2 at Naval Station Pensacola. Work includes steel pile repair, concrete deck replacement, fender system installation, utility upgrades, and cathodic protection.',
    agency_name: 'DEPT OF THE NAVY -- NAVFAC Southeast', solicitation_number: 'N69450-26-R-0005',
    deadline: '2026-05-15T14:00:00Z', publication_date: '2026-03-07T08:00:00Z', value_estimate: 12000000,
    status: 'active', active: true, source_system: 'sam.gov', source_url: 'https://sam.gov/opp/N6945026R0005',
    naics_codes: ['237990'], set_aside_description: null, pop_state: 'FL', type: 'Presolicitation',
  },
  {
    id: '12', external_id: 'FDOT-D4-2026-0087', title: 'Bridge Deck Overlay and Joint Repair - I-95 Broward County',
    description: 'Florida DOT District 4 requires bridge deck overlay, expansion joint replacement, and bearing pad replacement on I-95 overpasses in Broward County. Work includes traffic management plan and nighttime operations.',
    agency_name: 'Florida Department of Transportation -- District 4', solicitation_number: 'FDOT-D4-2026-0087',
    deadline: '2026-04-08T15:00:00Z', publication_date: '2026-03-02T09:00:00Z', value_estimate: 6700000,
    status: 'active', active: true, source_system: 'florida', source_url: 'https://fdot.gov/procurement',
    naics_codes: ['237310'], set_aside_description: null, pop_state: 'FL', type: 'Invitation to Bid',
  },
];

function filterTenders(params: Record<string, string | null>) {
  let results = [...SEED_TENDERS];
  const { q, source, state, status, naics, sort } = params;

  if (q) {
    const query = q.toLowerCase();
    results = results.filter(t =>
      t.title.toLowerCase().includes(query) ||
      t.description.toLowerCase().includes(query) ||
      (t.agency_name || '').toLowerCase().includes(query) ||
      (t.solicitation_number || '').toLowerCase().includes(query)
    );
  }
  if (source) results = results.filter(t => t.source_system === source);
  if (state) results = results.filter(t => t.pop_state === state);
  if (status === 'active') results = results.filter(t => t.active);
  else if (status) results = results.filter(t => t.status === status);
  if (naics) results = results.filter(t => t.naics_codes?.some(c => c.includes(naics)));

  switch (sort) {
    case 'deadline':
      results.sort((a, b) => new Date(a.deadline).getTime() - new Date(b.deadline).getTime());
      break;
    case 'value':
      results.sort((a, b) => (b.value_estimate || 0) - (a.value_estimate || 0));
      break;
    default:
      results.sort((a, b) => new Date(b.publication_date).getTime() - new Date(a.publication_date).getTime());
  }
  return results;
}

async function queryDB(params: Record<string, string | null>) {
  try {
    const { neon } = await import("@netlify/neon");
    const sql = neon();

    // Stats request
    if (params.stats === 'true') {
      const totalResult = await sql("SELECT COUNT(*) as count FROM tenders");
      const activeResult = await sql("SELECT COUNT(*) as count FROM tenders WHERE active = true");
      return {
        success: true,
        stats: { total: parseInt(totalResult[0].count), active: parseInt(activeResult[0].count), sources: 3 },
      };
    }

    // Build query
    let whereClause = "WHERE 1=1";
    const values: any[] = [];
    let paramIndex = 1;

    if (params.q) {
      whereClause += ` AND (title ILIKE $${paramIndex} OR description ILIKE $${paramIndex} OR agency_name ILIKE $${paramIndex})`;
      values.push(`%${params.q}%`);
      paramIndex++;
    }
    if (params.source) { whereClause += ` AND source_system = $${paramIndex}`; values.push(params.source); paramIndex++; }
    if (params.state) { whereClause += ` AND pop_state = $${paramIndex}`; values.push(params.state); paramIndex++; }
    if (params.status === 'active') { whereClause += ` AND active = true`; }
    else if (params.status) { whereClause += ` AND status = $${paramIndex}`; values.push(params.status); paramIndex++; }

    let orderBy = "ORDER BY publication_date DESC";
    if (params.sort === 'deadline') orderBy = "ORDER BY deadline ASC NULLS LAST";
    if (params.sort === 'value') orderBy = "ORDER BY value_estimate DESC NULLS LAST";

    const limit = Math.min(parseInt(params.limit || '50'), 100);

    const data = await sql(`SELECT * FROM tenders ${whereClause} ${orderBy} LIMIT ${limit}`, values);
    const countResult = await sql(`SELECT COUNT(*) as count FROM tenders ${whereClause}`, values);

    return {
      success: true,
      tenders: data,
      total: parseInt(countResult[0].count),
    };
  } catch (err: any) {
    console.error("DB query failed, using seed data:", err.message);
    return null;
  }
}

export default async (req: Request, context: Context) => {
  const url = new URL(req.url);
  const params: Record<string, string | null> = {
    q: url.searchParams.get('q'),
    source: url.searchParams.get('source'),
    state: url.searchParams.get('state'),
    status: url.searchParams.get('status'),
    naics: url.searchParams.get('naics'),
    sort: url.searchParams.get('sort'),
    limit: url.searchParams.get('limit'),
    stats: url.searchParams.get('stats'),
  };

  // Try DB first
  const dbResult = await queryDB(params);
  if (dbResult) {
    return new Response(JSON.stringify(dbResult), {
      headers: { "Content-Type": "application/json" },
    });
  }

  // Fallback to seed data
  if (params.stats === 'true') {
    return new Response(JSON.stringify({
      success: true,
      stats: { total: SEED_TENDERS.length, active: SEED_TENDERS.filter(t => t.active).length, sources: 3 },
      mode: 'demo',
    }), { headers: { "Content-Type": "application/json" } });
  }

  const results = filterTenders(params);
  const limit = Math.min(parseInt(params.limit || '50'), 100);

  return new Response(JSON.stringify({
    success: true,
    tenders: results.slice(0, limit),
    total: results.length,
    mode: 'demo',
  }), { headers: { "Content-Type": "application/json" } });
};

export const config: Config = {
  path: "/api/opportunities",
};
