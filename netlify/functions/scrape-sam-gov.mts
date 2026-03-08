import type { Context, Config } from "@netlify/functions";

// CONTRACT REF: Section 7 'SAM.gov integration'
export default async (req: Request, context: Context) => {
  const url = new URL(req.url);
  const limit = Math.min(parseInt(url.searchParams.get('limit') || '10'), 25);
  const keywords = url.searchParams.get('keywords');

  const apiKey = Netlify.env.get("SAM_GOV_API_KEY");
  if (!apiKey) {
    return new Response(JSON.stringify({ success: false, error: "SAM_GOV_API_KEY not set" }), {
      status: 500, headers: { "Content-Type": "application/json" },
    });
  }

  try {
    const formatDate = (d: Date) => {
      const m = (d.getMonth() + 1).toString().padStart(2, '0');
      const day = d.getDate().toString().padStart(2, '0');
      return `${m}/${day}/${d.getFullYear()}`;
    };

    const params = new URLSearchParams({
      api_key: apiKey,
      postedFrom: formatDate(new Date(Date.now() - 30 * 24 * 60 * 60 * 1000)),
      postedTo: formatDate(new Date()),
      ptype: 'o',
      limit: limit.toString(),
    });
    if (keywords) params.set('title', keywords);

    const response = await fetch(`https://api.sam.gov/opportunities/v2/search?${params}`, {
      headers: { Accept: 'application/json' },
    });

    if (!response.ok) {
      const errorText = await response.text();
      throw new Error(`SAM.gov API: ${response.status} - ${errorText}`);
    }

    const data = await response.json();
    const opportunities = data.opportunitiesData || [];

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
      naics_codes: opp.naicsCode ? [opp.naicsCode] : null,
      set_aside_description: opp.typeOfSetAsideDescription || null,
      pop_state: opp.placeOfPerformance?.state?.code || null,
      active: true,
      status: 'active',
      source_system: 'sam.gov',
    }));

    // Try to save to DB
    let saved = 0;
    try {
      const { neon } = await import("@netlify/neon");
      const sql = neon();

      for (const t of tenders) {
        await sql(`INSERT INTO tenders (external_id, title, description, source_url, publication_date, deadline,
                    solicitation_number, type, agency_name, naics_codes, set_aside_description, pop_state,
                    active, status, source_system)
                   VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15)
                   ON CONFLICT (external_id) DO UPDATE SET title=$2, description=$3, deadline=$6, updated_at=NOW()`,
          [t.external_id, t.title, t.description, t.source_url, t.publication_date, t.deadline,
           t.solicitation_number, t.type, t.agency_name, JSON.stringify(t.naics_codes), t.set_aside_description,
           t.pop_state, t.active, t.status, t.source_system]);
        saved++;
      }
    } catch (dbErr: any) {
      console.error("DB save failed:", dbErr.message);
    }

    return new Response(JSON.stringify({
      success: true,
      source: 'sam.gov',
      fetched: opportunities.length,
      saved,
      tenders: tenders.slice(0, 3),
      message: `Scraped ${opportunities.length} tenders from SAM.gov, saved ${saved} to DB`,
    }), { headers: { "Content-Type": "application/json" } });

  } catch (err: any) {
    return new Response(JSON.stringify({ success: false, error: err.message }), {
      status: 500, headers: { "Content-Type": "application/json" },
    });
  }
};

export const config: Config = {
  path: "/api/scrape/sam-gov",
};
