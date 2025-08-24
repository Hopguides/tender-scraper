-- IMPROVED Supabase Database Schema Export
-- Generated: 2025-08-17T14:16:11.291196
-- Project: https://iiuvcxvwzyottissoxks.supabase.co
-- Based on ACTUAL database structure and data
-- ============================================================

-- ACTUAL DATABASE DATA SUMMARY
-- ==================================================

-- Total Tenders: 398
-- Total Companies: 3
-- Total Capabilities: 107
-- Total Matches: 11

-- Recent Tenders:
--   43--ADAPTER,WEAR,FAN,FR (SPE7M425T272L)
--   65--BLOOD-FLUID WARMER (SPE2DS25T326V)
--   67--CASE,PHOTOGRAPHIC E (SPE8E925T3763)
--   61--CABLE ASSEMBLY,POWE (SPE4A025T4363)
--   59--RELAY,ELECTROMAGNET (SPE7M225T5862)

-- Required Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "vector";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- TABLE DEFINITIONS (Based on Actual Structure)
-- ==================================================

-- Table: tenders (398 records)
CREATE TABLE IF NOT EXISTS public.tenders (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    authority_id UUID REFERENCES public.authorities(id),
    external_id TEXT,
    source_url TEXT,
    title TEXT,
    publication_date TEXT,
    deadline TIMESTAMP WITH TIME ZONE,
    value_estimate TEXT,
    currency VARCHAR(3),
    raw_data TEXT,
    embedding VECTOR(768),
    embedding_model_name VECTOR(768),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    solicitation_number TEXT,
    description TEXT,
    type VARCHAR(50),
    base_type VARCHAR(50),
    archive_type VARCHAR(50),
    archive_date TIMESTAMP WITH TIME ZONE,
    active BOOLEAN DEFAULT true,
    set_aside_code VARCHAR(50),
    set_aside_description TEXT,
    organization_codes TEXT,
    pop_state TEXT,
    pop_zip TEXT,
    point_of_contact TEXT,
    office_address TEXT,
    naics_codes TEXT[],
    psc_codes TEXT,
    set_aside_types TEXT,
    place_of_performance_state TEXT,
    estimated_value_min TEXT,
    estimated_value_max TEXT,
    search_text TEXT
);

-- Table: authorities (16 records)
CREATE TABLE IF NOT EXISTS public.authorities (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT,
    authority_type TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    organization_code TEXT,
    parent_path_code TEXT,
    parent_path_name TEXT
);

-- Table: companies (3 records)
CREATE TABLE IF NOT EXISTS public.companies (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id),
    name TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    website TEXT,
    state TEXT,
    owner_id TEXT
);

-- Table: company_capabilities (107 records)
CREATE TABLE IF NOT EXISTS public.company_capabilities (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID REFERENCES public.companies(id),
    capability_text TEXT,
    capability_type VARCHAR(50),
    embedding VECTOR(768),
    embedding_model_name VECTOR(768),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    capability_category TEXT,
    is_primary BOOLEAN DEFAULT false,
    evidence_url TEXT,
    verified_date TEXT,
    source_document TEXT,
    extraction_method VARCHAR(50),
    confidence_score FLOAT,
    needs_review BOOLEAN DEFAULT true,
    parent_capability_id UUID REFERENCES public.parent_capabilitys(id),
    needs_embedding VECTOR(768),
    embedding_requested_at VECTOR(768),
    embedding_completed_at VECTOR(768),
    embedding_error VECTOR(768)
);

-- Table: tender_matches (11 records)
CREATE TABLE IF NOT EXISTS public.tender_matches (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID REFERENCES public.companies(id),
    tender_id UUID REFERENCES public.tenders(id),
    match_score FLOAT,
    status VARCHAR(50),
    missing_requirements TEXT[],
    ai_explanation TEXT,
    calculated_at TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    vector_score TEXT,
    keyword_score TEXT,
    combined_score TEXT
);

-- Table: saved_searches (0 records)
-- No data available for table saved_searches
-- Table: ai_conversations (0 records)
-- No data available for table ai_conversations
-- Table: notification_queue (0 records)
-- No data available for table notification_queue
-- Table: naics_codes (2075 records)
CREATE TABLE IF NOT EXISTS public.naics_codes (
    code TEXT,
    version INTEGER,
    title TEXT,
    description TEXT,
    parent_code TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    level INTEGER
);

-- Table: tender_requirements (0 records)
-- No data available for table tender_requirements
-- PERFORMANCE INDEXES
-- ==============================

CREATE INDEX IF NOT EXISTS idx_tenders_deadline ON public.tenders(deadline);
CREATE INDEX IF NOT EXISTS idx_tenders_active ON public.tenders(active);
CREATE INDEX IF NOT EXISTS idx_tenders_solicitation ON public.tenders(solicitation_number);
CREATE INDEX IF NOT EXISTS idx_tenders_embedding ON public.tenders USING ivfflat(embedding vector_cosine_ops);
CREATE INDEX IF NOT EXISTS idx_capabilities_company ON public.company_capabilities(company_id);
CREATE INDEX IF NOT EXISTS idx_capabilities_type ON public.company_capabilities(capability_type);
CREATE INDEX IF NOT EXISTS idx_capabilities_needs_embedding ON public.company_capabilities(needs_embedding);
CREATE INDEX IF NOT EXISTS idx_capabilities_embedding ON public.company_capabilities USING ivfflat(embedding vector_cosine_ops);
CREATE INDEX IF NOT EXISTS idx_matches_company ON public.tender_matches(company_id);
CREATE INDEX IF NOT EXISTS idx_matches_tender ON public.tender_matches(tender_id);
CREATE INDEX IF NOT EXISTS idx_matches_score ON public.tender_matches(match_score DESC);

-- ROW LEVEL SECURITY
-- ==============================

ALTER TABLE public.tenders ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.tenders
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.authorities ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.authorities
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.companies
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.company_capabilities ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.company_capabilities
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.tender_matches ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.tender_matches
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.saved_searches ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.saved_searches
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.ai_conversations ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.ai_conversations
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.notification_queue ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.notification_queue
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.naics_codes ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.naics_codes
    FOR ALL TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.tender_requirements ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Service role bypass" ON public.tender_requirements
    FOR ALL TO service_role USING (true) WITH CHECK (true);

-- CUSTOM FUNCTIONS
-- ==============================

-- Calculate cosine similarity between embeddings
CREATE OR REPLACE FUNCTION cosine_similarity(a vector, b vector)
RETURNS float
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN 1 - (a <=> b);
END;
$$;

-- Find similar tenders using embeddings
CREATE OR REPLACE FUNCTION find_similar_tenders(
    query_embedding vector,
    limit_count integer DEFAULT 10,
    threshold float DEFAULT 0.5
)
RETURNS TABLE(
    tender_id uuid,
    title text,
    similarity_score float
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.id as tender_id,
        t.title,
        1 - (t.embedding <=> query_embedding) as similarity_score
    FROM public.tenders t
    WHERE t.embedding IS NOT NULL
    AND t.active = true
    AND 1 - (t.embedding <=> query_embedding) > threshold
    ORDER BY t.embedding <=> query_embedding
    LIMIT limit_count;
END;
$$ LANGUAGE plpgsql;

-- Update timestamp function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- TRIGGERS
-- ====================

CREATE TRIGGER update_tenders_updated_at
    BEFORE UPDATE ON public.tenders
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_authorities_updated_at
    BEFORE UPDATE ON public.authorities
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_companies_updated_at
    BEFORE UPDATE ON public.companies
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_company_capabilities_updated_at
    BEFORE UPDATE ON public.company_capabilities
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tender_matches_updated_at
    BEFORE UPDATE ON public.tender_matches
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_naics_codes_updated_at
    BEFORE UPDATE ON public.naics_codes
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- SAMPLE DATA (Commented out - uncomment to insert)
-- ==================================================

/*
-- Sample data for tenders (398 total records)
-- INSERT INTO public.tenders VALUES
-- ('fed0ef9b-031e-4676-96ff-12698a41284a', '4f071869-22fa-4ccd-b9ca-b8f2257b7871', 'f1e12db365d34ed6a3a9f45a0bbe6c3e', 'https://sam.gov/opp/f1e12db365d34ed6a3a9f45a0bbe6c3e', '43--ADAPTER,WEAR,FAN,FR', '2025-08-04T00:00:00+00:00', NULL, NULL, 'USD', '{"noticeId": "f1e12db365d34ed6a3a9f45a0bbe6c3e", "title": "43--ADAPTER,WEAR,FAN,FR", "solicitationNumber": "SPE7M425T272L", "fullParentPathName": "DEPT OF DEFENSE.DEFENSE LOGISTICS AGENCY.DLA MARITIME.DLA MARITIME COLUMBUS.DLA LAND AND MARITIME", "fullParentPathCode": "097.97AS.DLA MARITIME.DLA MARITIME COLUMBS.SPE7M4", "postedDate": "2025-08-04", "type": "Award Notice", "baseType": "Award Notice", "archiveType": "auto15", "archiveDate": "2025-08-19", "typeOfSetAsideDescription": null, "typeOfSetAside": null, "responseDeadLine": null, "naicsCode": "333996", "naicsCodes": ["333996"], "classificationCode": "43", "active": "Yes", "award": {"date": "2025-08-04", "number": "SPE7M425P5733", "amount": "70535.00", "awardee": {"name": "DAWSON PRECISION, LLC", "ueiSAM": "UGJUUL9ZXGM9", "cageCode": "320P2"}}, "pointOfContact": [{"fax": null, "type": "primary", "email": "COLIN.BROWN@DLA.MIL", "phone": null, "title": null, "fullName": "Colin Brown614-692-8156"}], "description": "https://api.sam.gov/prod/opportunities/v1/noticedesc?noticeid=f1e12db365d34ed6a3a9f45a0bbe6c3e", "organizationType": "OFFICE", "officeAddress": {"zipcode": "43218-3990", "city": "COLUMBUS", "countryCode": "USA", "state": "OH"}, "placeOfPerformance": null, "additionalInfoLink": null, "uiLink": "https://sam.gov/opp/f1e12db365d34ed6a3a9f45a0bbe6c3e/view", "links": [{"rel": "self", "href": "https://api.sam.gov/prod/opportunities/v2/search?noticeid=f1e12db365d34ed6a3a9f45a0bbe6c3e&limit=1"}], "resourceLinks": null}', '[0.07757699,0.021642799,-0.019031322,-0.005715435,0.02130847,0.06190421,0.06825268,-0.014332189,-0.010728338,0.012692875,-0.027736146,0.07285487,0.03221827,0.033235144,-0.06070306,-0.028268583,0.03234748,0.019851524,-0.02886372,-0.029952412,-0.053759392,-0.051650673,-0.044936053,-0.03299237,-0.0059862835,-0.046020847,0.01299786,0.020362856,-0.014965721,-0.07014921,0.01779398,0.044967826,-0.009639692,-0.0062019243,0.01791733,0.016173184,-0.0134433005,-0.006976547,0.04077531,-0.036758136,-0.08671235,-0.03417952,-0.031917717,0.02200539,-0.022774259,0.025187772,0.009192117,0.042831883,-0.040902857,0.025654165,0.057154145,0.0096724685,-0.06403051,-0.009927211,-0.031720076,-0.05445781,-0.009053987,-0.08989436,0.03218132,0.02432519,0.01430315,-0.07366085,0.042006962,-0.022627654,-0.01719861,-0.02651728,-0.011881637,-0.053387053,-0.05560746,-0.03367265,-0.040899202,0.048841927,-0.0049620634,0.008045418,0.020868583,-0.024294285,0.017145364,-0.030983966,0.034591172,0.04002057,-0.050596766,0.044298,0.00529593,0.016079584,0.0015184234,-0.011749729,0.03854596,-0.028482754,-0.067335404,-0.036297884,0.07838304,0.069091976,-0.035518106,0.030543277,0.060951225,-0.038605448,-0.07603573,-0.07272624,0.08497375,0.02525528,-0.0703366,0.010916502,0.012789969,-0.0133971935,0.052056227,-0.02173253,-0.024288282,-0.029864937,-0.0789151,0.018363055,0.02877717,0.0126457615,0.059929725,0.035073508,0.020626327,0.02420232,0.004330677,0.008688064,-0.044165384,0.02734275,0.0139175095,0.06560887,0.034545347,0.084756516,0.052535705,-0.0180548,-0.00231196,-0.019965531,-0.047745183,-0.04706949,0.01609837,-0.018589506,0.03973505,0.026562653,-0.021131096,-0.010001532,0.042247873,-0.0041417847,-0.019577382,-0.0016068178,-0.032932896,-0.04331274,-0.10975107,-0.02226805,-0.0037549827,-0.024809942,0.038732246,0.09167518,0.0022327392,-0.014297296,-0.015711313,0.015580802,-0.0022532654,-0.017117945,-0.02208689,-0.015807718,0.012689208,-0.050939027,0.05526752,-0.021383509,0.04197292,-0.036627408,0.027399788,-0.018926555,0.005482317,-0.02183247,-0.056734473,-0.07664532,-0.0011013177,0.035101652,-0.026724912,-0.022089282,-0.04034408,-0.066921845,-0.01584464,0.057758775,0.001684516,0.019155767,-0.07067286,0.0065048626,0.07876796,0.031044517,-0.00810613,-0.04284555,0.012751002,0.024416298,-0.04205958,0.047200613,0.06683443,-0.009160589,0.071184896,-0.009923012,0.010124001,0.045369368,-0.010446423,0.031289253,-0.004163386,-0.05311593,-0.03734327,-0.028622044,0.02556994,0.026102215,-0.013175236,-0.07085631,0.001936742,0.05623443,-0.018492987,-0.05553495,0.03728598,0.024585929,-0.0032932197,-0.022332717,-0.015133085,-0.067438886,-0.017068164,0.012351336,0.035984434,0.059170015,0.06815643,-0.053364176,-0.02138056,-0.006180299,0.0053474493,0.0045622885,0.034106407,0.07828527,-0.021935524,0.003297679,0.016494323,-0.046265718,0.013243083,0.031220077,-0.014915174,0.03611916,-0.020342536,0.01570603,0.012230022,-0.020302666,-0.036329396,-0.008647387,0.021290058,0.028594617,0.043057684,-0.023832627,-0.0074742986,-0.014121685,0.024076406,0.048833635,-0.0049673025,-0.043014817,0.020121753,0.009785378,-0.006621125,-0.024122046,-0.030905362,0.005199158,0.05161656,0.0105992,-0.038213074,-0.010068839,0.049281944,-0.050425872,0.0069088168,-0.008855832,-0.046291795,-0.04941715,-0.0010884783,-0.029481148,0.0058649667,-0.02549564,0.009922757,-0.029939793,-0.03739848,0.004114531,-0.04501266,-0.0036891932,-0.052295875,-0.0013868839,-0.008684221,-0.016958574,-0.021440439,-0.0040621655,0.01302024,-0.024076072,0.006966769,-0.06859325,-0.012777982,0.017046697,0.020639408,-0.026462473,0.04140406,0.013276759,-0.02525092,-0.057857268,0.017030802,-0.0060610264,0.01649648,0.016704394,-0.07483849,-0.0016471933,0.017458107,0.030805113,-0.047957752,0.028751608,-0.015613256,-0.034605823,-0.01644937,-0.008036346,-0.045998864,-0.037763383,0.028914126,0.023213163,0.0053525153,-0.024214026,-0.045555044,0.0463358,-0.13462768,0.017718961,-0.011151703,0.06723282,0.060617927,0.0071808114,-0.03523081,0.019384023,0.012283492,-0.018314881,-0.011082264,-0.021263702,0.006828512,-0.0017618403,0.01979251,0.016050855,0.020766111,-0.04915182,-0.0105869165,0.06362368,-0.030910166,-0.032137204,0.07509814,-0.018049212,0.045542046,0.009139294,0.040467944,0.021753103,-0.019558731,-0.05280511,0.030539436,0.026711855,0.037186373,-0.027583037,0.061007183,0.061727468,-0.0050774585,-0.0124899745,0.016533589,0.022196222,0.070535235,0.026399732,0.03408596,-0.02431477,0.009390139,0.044679496,0.0075608864,0.034009274,0.04081481,0.009590504,0.048609484,0.038175944,0.00565755,-0.061937943,0.023234466,0.009972605,0.020493295,-0.043061562,-0.02907977,-0.050077222,-0.08522883,0.051845558,-0.019799758,-0.01217583,0.006463818,-0.013788504,-0.027242463,0.026497848,-0.008125949,0.08010138,-0.07289185,0.0015088732,-0.026599562,-0.0054042195,0.012186131,0.08426676,0.029222572,0.021010516,0.042833183,0.0287103,-0.015989294,0.03084369,0.08062705,-0.034038935,0.028311955,-0.023587566,0.07833404,-0.014266463,0.014010806,-0.042446412,0.053958613,0.017640082,0.02632406,0.013939576,-0.021646656,-0.024505148,0.023755142,0.006744965,-0.04213403,-0.004803344,0.04122157,0.029052004,0.043606523,0.033614453,-0.0015776997,0.007878096,0.03281635,-0.0036673392,-0.007210691,-0.003290507,-0.046687797,-0.010133322,0.0018332716,0.0070350883,0.0022391446,0.03188788,0.029552666,0.05368216,0.0020941177,0.03153002,0.019587643,-0.034718003,-0.010834351,0.047207464,-0.0118804695,0.0066959076,0.014101289,0.0064449417,-0.023494609,0.05981167,-0.0031216925,0.007610383,-0.038582563,-0.029698256,0.008264808,-0.0019336515,0.024534537,-0.07322836,-0.069552146,0.02750974,0.07832032,0.019067157,-0.03476968,-0.011704289,-0.053186268,-0.019759282,0.051925566,0.047685023,-0.025265617,-0.013513295,-0.045266885,0.071682386,0.0071698306,0.077033564,0.03463506,0.038029283,0.040767036,-0.0119046895,-0.050133146,-0.0019724478,0.06280895,-0.0097434465,0.0015275013,-0.0055172914,-0.044275414,-0.0052977186,0.01656639,0.0076375287,0.02612657,-0.015816743,0.0050908662,-0.026388446,0.00810356,-0.021949513,-0.006349174,-0.0034567674,-0.0045758793,-0.02495822,-0.017286954,-0.06917144,0.060888182,0.04585789,-0.00217007,0.050771214,0.06678407,0.05533059,-0.016643852,-0.02102232,-0.024385037,0.014313389,-0.031421956,-0.03139925,0.028410738,0.014573462,0.02486869,-0.009645692,0.009066307,0.003676997,-0.0066662645,0.008804919,-0.04103649,0.04345532,-0.00097107224,0.103820786,-0.0021808855,-0.029013183,0.02825023,-0.05765652,0.036040552,-0.025269732,0.01372236,-0.043833878,0.023439832,0.05051925,-0.0024797835,0.049773257,0.014562869,0.054554585,0.0044699935,0.0783438,0.009847507,0.008311871,0.060160067,0.012054108,-0.0081908,0.012074105,0.046934992,0.05950447,0.00086323573,0.06025669,-0.0046697576,-0.021437144,0.0010434887,0.059634868,-0.02235793,-0.02318882,-0.015826985,0.041277025,0.04121323,-0.050073814,0.033735305,-0.016804613,-0.010477237,-0.0025296593,0.02791983,-0.06851336,0.0321537,0.0030872177,0.035730354,-0.017974822,-0.026693901,0.05210975,-0.050139517,-0.00906728,0.018100282,0.009963228,0.025736881,-0.013071973,0.037067026,-0.047976486,-0.013898284,-0.019109817,-0.0033308761,-0.020900248,0.019549318,0.0075791487,0.024506666,-0.020019073,0.05006546,-0.05664606,-0.0052203727,-0.02231113,-0.00069742027,0.019594487,-0.019995298,-0.048343178,0.006286609,-0.058367368,-0.015507344,-0.028636884,-0.033299442,0.028801914,0.036536973,0.024950366,-0.016646495,-0.05290802,0.014856388,-0.04853038,-0.042413812,-0.030310687,-0.016845733,-0.06377739,-0.008966077,0.016479246,-0.024725286,0.022300525,-0.04499432,-0.08539225,-0.0466301,-0.0018978113,-0.05743542,-0.044491,-0.011804006,0.007922344,0.040342458,-0.03535206,0.009333926,-0.03396255,-0.03707796,-0.039591353,0.005353304,0.012226274,0.040382225,0.06010535,0.007121865,0.026746253,0.037101172,-0.014952003,-0.039798673,0.023043023,0.00071624137,0.015526274,0.009437694,-0.04391223,0.04900804,0.006300611,0.017534688,-0.004358808,-0.041331533,0.028561343,-0.008443448,-0.007944785,0.033105254,0.049237914,0.01193637,0.073136434,-0.048265878,-0.00689372,-0.0551172,-0.016576994,-0.08017309,-0.0027275158,0.039692305,-0.0010165683,0.019317916,-0.01221036,-0.044761144,-0.027124314,-0.008164681,0.0049655284,-0.06215983,-0.011385363,0.0017475743,-0.0045458586,0.005260484,-0.06971024,-0.02638479,0.025623064,-0.022190345,-0.0145476675,-0.012375812,0.0006258236,-0.027406894,-0.019887641,0.00034236873,-0.008002741,-0.022095567,-0.0298742,0.0065731253,0.018770698,0.055341695,0.000761867,-0.019483598,0.009273315,-0.018980356,-0.013332499,-0.027258754,-0.00052093476,0.011873823,0.037704658,-0.011889422,-0.014961119,-0.043757733,0.069060795,-0.029902834,0.03142931,-0.058769997,-0.049753517,0.027348509,-0.046658035,0.050310366,0.0334893,-0.03250903,0.007290962,-0.06568047,-0.015509004,0.06899973,-0.007777081,-0.019199917,0.0299475,0.02556995,0.042902444,0.03496743,0.002833663,0.051331148,-0.020556066,0.037832074,0.038270295,0.013299261,0.039851826,-0.03684038,-0.04218,-0.044943757,0.049806144,0.031996455,-0.015803149,0.02640067,0.027625334,-0.01996493,0.041146383,0.009764788,-0.05466974,-0.049283847,-0.054138765,0.05528937,0.004742922,-0.031160576,-0.016745068,-0.022155462,0.0036175777,-0.002061083,0.011379447,0.048124403,-0.0005925234,-0.049754757,0.029791592,-0.021080744,0.008899339,0.027468998,-0.018297693,0.007057603,-0.017045833,0.040509652,0.013881756,-0.021718537,0.018684294,-0.01925555,0.053433023,0.022171851,-0.03154652,0.08546784,-0.022690803]', 'text-embedding-004', '2025-08-09T14:13:46.088672+00:00', '2025-08-17T12:13:54.532317+00:00', 'SPE7M425T272L', '# SAM.gov

Skip to main content

![](https://sam.gov/sfe/assets/uswds/img/us_flag_small.png)

An official website of the United States government

Here’s how you know

Here’s how you know

You have 2 new alerts

Show / Hide Alerts

AVOID BioPreferred Reporting: Thursday - Saturday

Show Details  Aug 13, 2025
BioPreferred Reporting will transition to a modernized interface to improve the reporting experience.  For technical reasons, we cannot freeze or prevent reporting during this transition.

Users are cautioned to **NOT report** Biopreferred from **9:00 AM on Thursday 08/14 through 5:00 PM on Saturday 08/16**.  Any reported data may be lost.

Extended SAM Maintenance Window

Show Details  Aug 8, 2025
[SAM.gov](http://sam.gov/) will experience an extended period of maintenance Friday evening, August 15th, 2025. [SAM.gov](http://sam.gov/) sign-in will be disabled due to planned maintenance from 8 pm EDT on Friday, August 15th, 2025 until approximately 12 am on Saturday, August 16th, 2025.  Users of [SAM.gov](http://sam.gov/) will be unable to complete entity registrations and other processes that require sign-in during this window.  Thank you for your understanding.

See All Alerts

See All Alerts

[![SAM.gov](https://sam.gov/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/ "Home")

Menu

Close

- [Home](https://sam.gov/)
- [Search](https://sam.gov/search/)
- [Data Bank](https://sam.gov/reports/awards/standard)
- [Data Services](https://sam.gov/data-services)
- [Help](https://sam.gov/help)

- Sign In

## 404

## Page Not Found

Sorry, we couldn''t find that page on SAM.gov. Here are several suggestions to help you find what you’re looking for:

[Try again your site search](https://sam.gov/search)

[Return to the SAM.gov home page](https://sam.gov/)

Check out our Help page

If the problem persists or you can not still look up something, or to report a website issue, please [contact Federal Help Desk](https://fsd.gov/fsd-gov/home.do)

Go Back

Feedback

We welcome you to provide feedback on this site.

If you have a technical issue or need a question answered, please go to the [Federal Service Desk.](http://fsd.gov/)

Submit

Our Website

- [About This Site](https://sam.gov/about/this-site)
- [Our Community](https://interact.gsa.gov/group/integrated-award-environment-iae-industry-community)
- [Release Notes](https://www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)
- [System Alerts](https://sam.gov/alerts)

Our Partners

- [Acquisition.gov](https://acquisition.gov/)
- [USASpending.gov](https://usaspending.gov/)
- [Grants.gov](https://grants.gov/)
- [More Partners](https://sam.gov/about/partners)

Policies

- [Terms of Use](https://sam.gov/about/terms-of-use)
- [Privacy Policy](https://sam.gov/about/terms-of-use#privacy)
- [Restricted Data Use](https://sam.gov/about/terms-of-use#restricted)
- [Freedom of Information Act](https://www.gsa.gov/reference/freedom-of-information-act-foia)
- [Accessibility](https://sam.gov/about/accessibility)

Customer Service

- [Help](https://sam.gov/help)
- [Check Entity Status](https://sam.gov/content/status-tracker)
- [Federal Service Desk](https://www.fsd.gov/gsafsd_sp/?id=gsa_landing)
- [External Resources](https://sam.gov/about/external-resources)
- [Contact](https://sam.gov/about/contact)

Our Website

- [About This Site](https://sam.gov/about/this-site)
- [Our Community](https://interact.gsa.gov/group/integrated-award-environment-iae-industry-community)
- [Release Notes](https://www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)
- [System Alerts](https://sam.gov/alerts)

Our Partners

- [Acquisition.gov](https://acquisition.gov/)
- [USASpending.gov](https://usaspending.gov/)
- [Grants.gov](https://grants.gov/)
- [More Partners](https://sam.gov/about/partners)

Policies

- [Terms of Use](https://sam.gov/about/terms-of-use)
- [Privacy Policy](https://sam.gov/about/terms-of-use#privacy)
- [Restricted Data Use](https://sam.gov/about/terms-of-use#restricted)
- [Freedom of Information Act](https://www.gsa.gov/reference/freedom-of-information-act-foia)
- [Accessibility](https://sam.gov/about/accessibility)

Customer Service

- [Help](https://sam.gov/help)
- [Check Entity Status](https://sam.gov/content/status-tracker)
- [Federal Service Desk](https://www.fsd.gov/gsafsd_sp/?id=gsa_landing)
- [External Resources](https://sam.gov/about/external-resources)
- [Contact](https://sam.gov/about/contact)

[![GSA Logo](https://sam.gov/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)

WARNING

This is a U.S. General Services Administration Federal Government computer system that is **"FOR OFFICIAL USE ONLY."** This system is subject to monitoring. Individuals found performing unauthorized activities are subject to disciplinary action including criminal prosecution.


This system contains Controlled Unclassified Information (CUI). All individuals viewing, reproducing or disposing of this information are required to protect it in accordance with 32 CFR Part 2002 and GSA Order CIO 2103.2 CUI Policy.


SAM.gov

An official website of the U.S. General Services Administration

**Description:** SAM.gov The System for Award Management (SAM) is the Official U.S. Government system that consolidated the capabilities of CCR/FedReg, ORCA, and EPLS', 'Award Notice', 'Award Notice', NULL, '2025-08-19T00:00:00+00:00', true, NULL, NULL, NULL, NULL, NULL, '[{"fax": null, "type": "primary", "email": "COLIN.BROWN@DLA.MIL", "phone": null, "title": null, "fullName": "Colin Brown614-692-8156"}]', '{"zipcode": "43218-3990", "city": "COLUMBUS", "countryCode": "USA", "state": "OH"}', '["333996"]', NULL, NULL, NULL, NULL, NULL, '''/)'':114,130,164,204,267,331,361,365,369,459,463,467 ''/about/accessibility)'':403,501 ''/about/contact)'':430,528 ''/about/external-resources)'':426,524 ''/about/partners)'':374,472 ''/about/terms-of-use#privacy)'':386,484 ''/about/terms-of-use#restricted)'':392,490 ''/about/terms-of-use)'':381,479 ''/about/this-site)'':340,438 ''/alerts)'':355,453 ''/content/status-tracker)'':415,513 ''/data-services)'':218 ''/fsd-gov/home.do)'':298 ''/group/integrated-award-environment-iae-industry-community)'':345,443 ''/gsafsd_sp/?id=gsa_landing)'':421,519 ''/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)'':350,448 ''/help)'':222,409,507 ''/reference/freedom-of-information-act-foia)'':399,497 ''/reports/awards/standard)'':213 ''/search)'':258 ''/search/)'':208 ''/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)'':533 ''/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/'':197 ''/sfe/assets/uswds/img/us_flag_small.png)'':13 ''00'':84,91 ''08/14'':88 ''08/16'':95 ''12'':152 ''13'':48 ''15th'':125,148 ''16th'':157 ''2'':34 ''2002'':598 ''2025'':49,110,126,149,158 ''2103.2'':603 ''32'':595 ''404'':225 ''43'':1 ''5'':90 ''8'':109,142 ''9'':83 ''access'':400,498 ''accord'':593 ''acquisition.gov'':358,360,456,458 ''acquisition.gov/)'':359,457 ''act'':396,494 ''action'':567 ''activ'':562 ''adapt'':2 ''administr'':541,615 ''alert'':36,39,190,193,352,450 ''answer'':321 ''approxim'':151 ''aug'':47,108 ''august'':124,147,156 ''avoid'':40 ''award'':621 ''back'':300 ''bank'':210 ''biopref'':41,50,81 ''cannot'':67 ''capabl'':633 ''caution'':77 ''ccr/fedreg'':635 ''cfr'':596 ''check'':268,410,508 ''cio'':602 ''close'':200 ''communiti'':342,440 ''complet'':169 ''comput'':544 ''consolid'':631 ''contact'':292,427,525 ''contain'':573 ''content'':10 ''control'':574 ''couldn'':231 ''crimin'':569 ''cui'':577,604 ''custom'':404,502 ''data'':98,209,214,388,486 ''descript'':616 ''desk'':295,328,418,516 ''detail'':46,107 ''disabl'':136 ''disciplinari'':566 ''dispos'':583 ''due'':137 ''edt'':144 ''entiti'':170,411,509 ''epl'':638 ''even'':123 ''experi'':62,116 ''extend'':102,118 ''extern'':422,520 ''fan'':4 ''feder'':293,326,416,514,542 ''feedback'':301,307 ''find'':233,245 ''found'':228,559 ''fr'':5 ''freedom'':393,491 ''freez'':68 ''friday'':122,146 ''fsd.gov'':297,330 ''fsd.gov/)'':329 ''fsd.gov/fsd-gov/home.do)'':296 ''general'':539,613 ''go'':299,323 ''govern'':21,543,628 ''grants.gov'':366,368,464,466 ''grants.gov/)'':367,465 ''gsa'':529,600 ''help'':219,243,271,294,406,504 ''hide'':38 ''home'':198,201,263 ''improv'':59 ''includ'':568 ''individu'':558,579 ''inform'':395,493,576,586 ''interact.gsa.gov'':344,442 ''interact.gsa.gov/group/integrated-award-environment-iae-industry-community)'':343,441 ''interfac'':57 ''issu'':290,316 ''know'':26,31 ''logo'':530 ''look'':249,282 ''lost'':101 ''main'':9 ''mainten'':104,121,140 ''manag'':622 ''may'':99 ''menu'':199 ''modern'':56 ''monitor'':557 ''need'':318 ''new'':35 ''note'':347,445 ''offici'':15,549,608,626 ''orca'':636 ''order'':601 ''page'':226,235,264,272 ''part'':597 ''partner'':357,371,455,469 ''perform'':560 ''period'':119 ''persist'':276 ''plan'':139 ''pleas'':291,322 ''pm'':92,143 ''polici'':375,383,473,481,605 ''prevent'':70 ''privaci'':382,480 ''problem'':275 ''process'':174 ''prosecut'':570 ''protect'':590 ''provid'':306 ''question'':320 ''re'':248 ''reason'':65 ''registr'':171 ''releas'':346,444 ''report'':42,51,61,71,80,97,287 ''reproduc'':581 ''requir'':176,588 ''resourc'':423,521 ''restrict'':387,485 ''return'':259 ''sam'':103,623 ''sam.gov'':6,12,111,113,127,129,161,163,194,196,203,207,212,217,221,237,257,262,266,339,354,373,380,385,391,402,408,414,425,429,437,452,471,478,483,489,500,506,512,523,527,532,606,617 ''sam.gov/)'':112,128,162,202,265 ''sam.gov/about/accessibility)'':401,499 ''sam.gov/about/contact)'':428,526 ''sam.gov/about/external-resources)'':424,522 ''sam.gov/about/partners)'':372,470 ''sam.gov/about/terms-of-use#privacy)'':384,482 ''sam.gov/about/terms-of-use#restricted)'':390,488 ''sam.gov/about/terms-of-use)'':379,477 ''sam.gov/about/this-site)'':338,436 ''sam.gov/alerts)'':353,451 ''sam.gov/content/status-tracker)'':413,511 ''sam.gov/data-services)'':216 ''sam.gov/help)'':220,407,505 ''sam.gov/reports/awards/standard)'':211 ''sam.gov/search)'':256 ''sam.gov/search/)'':206 ''sam.gov/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)'':531 ''sam.gov/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/'':195 ''sam.gov/sfe/assets/uswds/img/us_flag_small.png)'':11 ''saturday'':44,94,155 ''search'':205,255 ''see'':188,191 ''servic'':215,327,405,417,503,515,540,614 ''sever'':240 ''show'':37,45,106 ''sign'':132,178,223 ''sign-in'':131,177 ''site'':254,310,337,435 ''skip'':7 ''someth'':284 ''sorri'':229 ''spe7m425t272l'':639 ''state'':20 ''status'':412,510 ''still'':281 ''subject'':555,564 ''submit'':332 ''suggest'':241 ''system'':351,449,545,553,572,619,629 ''technic'':64,315 ''term'':376,474 ''thank'':183 ''thursday'':43,87 ''transit'':53,74 ''tri'':251 ''u.s'':538,612,627 ''unabl'':167 ''unauthor'':561 ''unclassifi'':575 ''understand'':187 ''unit'':19 ''usaspending.gov'':362,364,460,462 ''usaspending.gov/)'':363,461 ''use'':378,389,476,487,550 ''user'':75,159 ''view'':580 ''warn'':534 ''wear'':3 ''websit'':16,289,334,432,609 ''welcom'':303 ''window'':105,182 ''www.fsd.gov'':349,420,447,518 ''www.fsd.gov/gsafsd_sp/?id=gsa_landing)'':419,517 ''www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)'':348,446 ''www.gsa.gov'':398,496 ''www.gsa.gov/reference/freedom-of-information-act-foia)'':397,495'),
-- ('160671e0-2b93-4d4a-9cb0-0f1176363b31', '4f071869-22fa-4ccd-b9ca-b8f2257b7871', 'e87683dcb43b4841a09ef4610ccffe4f', 'https://sam.gov/opp/e87683dcb43b4841a09ef4610ccffe4f', '65--BLOOD-FLUID WARMER', '2025-08-03T00:00:00+00:00', NULL, NULL, 'USD', '{"noticeId": "e87683dcb43b4841a09ef4610ccffe4f", "title": "65--BLOOD-FLUID WARMER", "solicitationNumber": "SPE2DS25T326V", "fullParentPathName": "DEPT OF DEFENSE.DEFENSE LOGISTICS AGENCY.TROOP SUPPORT MEDICAL.DLA TROOP SUPPORT", "fullParentPathCode": "097.97AS.DLA TRP SUPT MED.SPE2DS", "postedDate": "2025-08-03", "type": "Combined Synopsis/Solicitation", "baseType": "Combined Synopsis/Solicitation", "archiveType": "autocustom", "archiveDate": "2025-09-10", "typeOfSetAsideDescription": "Total Small Business Set-Aside (FAR 19.5)", "typeOfSetAside": "SBA", "responseDeadLine": "2025-08-11", "naicsCode": "339112", "naicsCodes": ["339112"], "classificationCode": "65", "active": "Yes", "award": null, "pointOfContact": [{"fax": null, "type": "primary", "email": "DibbsBSM@dla.mil", "phone": null, "title": null, "fullName": "Questions regarding this solicitation should be emailed to the buyer listed in block 5 of the solicitation document which can be found under the Additional Information link.\nIf the Additional Information link does not work, please go to https://www.dibbs.bsm.dla.mil/Solicitations/ and type the solicitation number in the Global Search box.\n"}], "description": "https://api.sam.gov/prod/opportunities/v1/noticedesc?noticeid=e87683dcb43b4841a09ef4610ccffe4f", "organizationType": "OFFICE", "officeAddress": {"zipcode": "19111", "city": "PHILADELPHIA", "countryCode": "USA", "state": "PA"}, "placeOfPerformance": null, "additionalInfoLink": null, "uiLink": "https://sam.gov/opp/e87683dcb43b4841a09ef4610ccffe4f/view", "links": [{"rel": "self", "href": "https://api.sam.gov/prod/opportunities/v2/search?noticeid=e87683dcb43b4841a09ef4610ccffe4f&limit=1"}], "resourceLinks": null}', '[0.08094292,0.025732214,-0.020358555,-0.00990024,0.019255616,0.051440183,0.06308821,-0.0003372692,-0.008298248,0.01251621,-0.015677184,0.078934,0.031486075,0.028981404,-0.06552583,-0.0352153,0.044399194,0.0011731394,-0.029348636,-0.033668786,-0.06199988,-0.04344108,-0.055714384,-0.033653356,-0.014269079,-0.05054013,0.0055278805,0.0129744625,-0.0045208167,-0.061584193,0.027206179,0.057330247,-0.0064981817,0.0030515206,0.012325988,0.012615367,-0.0076077296,-0.015337581,0.04262789,-0.035100237,-0.07408328,-0.038453154,-0.027964652,0.024261242,-0.009479675,0.019938132,0.0018379666,0.04013269,-0.03322574,0.021928236,0.069248594,-0.004056609,-0.059218347,-0.013397742,-0.017306034,-0.058268975,-0.0025381206,-0.09149101,0.040939987,0.017315187,0.012207563,-0.084800996,0.028983988,-0.027744835,-0.022676291,-0.02720173,-0.011196534,-0.06296397,-0.059541255,-0.049399186,-0.050921466,0.035435393,0.0017472958,0.012761578,0.009804417,-0.018267486,0.0150541095,-0.04180906,0.03046665,0.032048628,-0.050995495,0.038241673,-0.0025639914,0.0095511805,0.0050841444,-0.01688871,0.019744867,-0.00973864,-0.06424905,-0.030326849,0.10222988,0.07318363,-0.046645433,0.024913428,0.060886435,-0.050684784,-0.06671678,-0.07970845,0.089627974,0.023971178,-0.050468273,0.0013830722,0.007830224,-0.032617588,0.04975917,-0.013882986,-0.03642202,-0.033981983,-0.07598851,0.01894657,0.04105752,0.019191872,0.059008114,0.051072102,0.010632158,0.024134079,0.0077748713,0.012139388,-0.046536867,0.013480821,0.013313532,0.07585498,0.029249905,0.08111793,0.05159852,-0.013465398,-0.003105323,-0.027368471,-0.04516555,-0.042485505,0.012001091,-0.0061651357,0.0696452,0.027525987,-0.02672625,-0.006011056,0.04023905,-0.01441247,-0.01137879,0.005918251,-0.024909375,-0.02924553,-0.098048136,-0.019491078,-0.020234112,-0.031958178,0.0508262,0.08286828,-0.00035948164,-0.04040038,-0.031357516,0.021785935,0.022512332,-0.032286894,-0.02945114,-0.0092493715,0.020526549,-0.03473371,0.03482508,-0.0077939243,0.03874185,-0.041446615,0.025475513,0.0077444417,0.009373725,-0.028730163,-0.052861277,-0.06476223,0.0013583249,0.03550387,-0.014873579,-0.021544924,-0.05193052,-0.069585696,-0.015619973,0.06400467,0.010927712,0.023923436,-0.075723454,0.002953232,0.072420426,0.020725545,-0.003916394,-0.031975877,-0.006809113,0.032696713,-0.016683713,0.037007652,0.062525146,-0.0026048848,0.05344964,0.00019807431,0.003906721,0.04290765,-0.021839514,0.021281984,-0.0048789387,-0.05099423,-0.038156934,-0.011388571,0.027297862,0.037202965,-0.016222224,-0.06777517,-0.01710774,0.05604295,-0.02147804,-0.04652886,0.04198541,0.030692417,-0.022716997,-0.010320359,-0.015463262,-0.07503492,-0.010741518,0.002309352,0.0224314,0.051168494,0.067534484,-0.050158065,-0.024138657,0.00547321,-0.0061866967,0.00817422,0.04674796,0.0771345,-0.03535247,-0.0058821407,0.0121561475,-0.053595863,0.012225078,0.022358542,-0.008149654,0.02314193,-0.0018667964,0.022787366,0.019701377,-0.021127628,-0.025544383,0.003529563,0.019564508,0.026184242,0.044766653,-0.014301689,-0.011085956,-0.0119159585,0.02365367,0.056247808,-0.0126108555,-0.0464756,0.016631195,0.012508056,-0.006321166,-0.018888377,-0.028788466,0.008899273,0.039177336,0.010940607,-0.037047736,-0.0069898157,0.059604783,-0.041838955,-0.0057744207,-0.01237121,-0.038163573,-0.055660475,-0.009705724,-0.032687947,0.011914172,-0.012523346,0.029071406,-0.030060884,-0.0416344,0.004674504,-0.046230204,-0.010378496,-0.058027398,0.00082211324,-0.009003195,-0.019237593,-0.01943006,0.005789698,0.00071491854,-0.01837192,-0.004372184,-0.060891844,-0.011997267,0.0044744695,0.021157235,-0.02749013,0.045377858,0.023678485,-0.014765897,-0.054310184,0.01399667,-0.012691435,0.018038081,0.009038519,-0.08173742,-0.01007701,0.015847879,0.02697035,-0.044027988,0.034561004,-0.01136479,-0.019645518,-0.019407079,-0.019179357,-0.051745366,-0.01428593,0.015057151,0.0076792864,0.008556334,-0.027673848,-0.03854859,0.045003444,-0.11800585,0.019491933,-0.013204954,0.07945493,0.0436866,0.0025748396,-0.025677314,0.008906773,0.019944187,-0.027832745,-0.008151083,-0.027106393,0.0036409954,-0.008845092,0.027909407,0.0075097317,0.025136182,-0.030978123,-0.00150888,0.06525646,-0.03068866,-0.01766456,0.060355883,-0.02303554,0.041134,-0.004070342,0.042222027,0.01152949,-0.023219729,-0.040846985,0.03147018,0.018856626,0.030883336,-0.020031229,0.050682697,0.0634163,-0.008680826,-0.013770314,0.02681954,0.027714761,0.06620182,0.047907066,0.025716938,-0.017602647,-0.0037378953,0.0476751,0.00464218,0.035585932,0.03810756,0.0121099455,0.047284234,0.029670937,0.019869385,-0.049857717,0.035036724,0.015492147,0.021158539,-0.038920034,-0.027506981,-0.076645896,-0.07527169,0.061837006,-0.034799613,-0.010567757,-0.00091231114,-0.012302244,-0.008915242,0.023007937,-0.0021248865,0.079801895,-0.08423025,-0.0059016217,-0.021076024,-0.019624118,0.001440761,0.09232019,0.016323691,0.004381326,0.051968526,0.026311295,-0.012962744,0.033599988,0.07106586,-0.04038212,0.019441523,-0.022678938,0.077677175,-0.0054176985,0.022622813,-0.04647865,0.053509466,0.029699743,0.03080941,0.014884681,-0.030781273,-0.03397372,0.034715872,0.0041545657,-0.034700204,-0.0025342046,0.06988347,0.02553076,0.055112194,0.047999043,-0.0135078095,0.016592998,0.03945742,-0.012282842,-0.026148893,-0.01390799,-0.048805594,-0.012525203,-0.009979818,-0.006658355,0.002955793,0.043877006,0.030355694,0.058536693,-0.011544992,0.025516504,0.02900208,-0.038179245,-0.014319779,0.0503587,-0.022567837,0.010350977,0.023220738,0.015449985,-0.023152085,0.054790635,0.0069108866,-0.0024915235,-0.02936395,-0.020697216,-0.005906356,0.0015354952,0.01998066,-0.07069363,-0.063361205,0.02442457,0.07363651,0.016160278,-0.013943114,-0.00968797,-0.03738608,-0.023127077,0.042386916,0.04626124,-0.024902351,-0.009764187,-0.038427237,0.06990079,0.010462256,0.086512096,0.030857284,0.0391663,0.05482025,-0.019891523,-0.04209134,0.0054945806,0.061230447,0.0013482692,-0.011284347,0.01031021,-0.050342306,0.0039308593,0.001772869,-0.0046040798,0.013368097,-0.01997139,0.008359998,-0.031144597,0.011806553,-0.018833304,-0.0035889093,0.011206149,-0.015909098,-0.018100668,-0.018396804,-0.06767399,0.04783936,0.04885779,-0.0014878479,0.050028186,0.07164408,0.06004186,-0.014236532,-0.015127457,-0.043752547,0.026573189,-0.03474166,-0.024593255,0.025464246,0.011752591,0.023081854,-0.027644513,0.011150325,-0.0060736323,-0.0048497017,0.023105023,-0.03883079,0.044340935,-0.02459043,0.09629,-0.0034428874,-0.039881732,0.0333861,-0.05509782,0.037561443,-0.014588179,0.02592336,-0.046646804,0.039303463,0.04950797,-0.021493843,0.051518597,0.02031711,0.05862406,-0.004442438,0.069451384,0.016754184,0.0096972445,0.052157387,0.022622168,-0.0032063068,0.012207615,0.030632017,0.0649877,-0.010439744,0.074183494,0.013915503,-0.008901843,0.009922803,0.06972527,-0.024469443,-0.020964686,-0.009268451,0.045996502,0.04549164,-0.042969655,0.052490365,-0.023498718,-0.018675493,-0.011904759,0.0346888,-0.07632386,0.03666443,0.011246417,0.01860358,0.004433226,-0.023027238,0.034760833,-0.04466611,0.004920103,0.03320405,0.016503125,0.032774426,-0.006706142,0.04507556,-0.050595656,-0.010133369,-0.016255097,-0.0072358837,-0.019030914,0.010340826,0.0025843047,0.02116414,-0.03061958,0.047453564,-0.06266705,0.00061014236,-0.038858306,-0.00233024,0.023893548,-0.015407213,-0.046370037,0.006958704,-0.045612324,-0.0038754577,-0.029752186,-0.03064394,0.029447386,0.0329387,0.022489402,-0.020298777,-0.05545624,0.0268853,-0.050938863,-0.039250985,-0.019404555,-0.023867028,-0.050786555,-0.012272016,0.028893722,-0.009309413,0.016962044,-0.053797483,-0.09233048,-0.05512048,0.004445277,-0.06363741,-0.037792616,-0.01399244,0.015182022,0.033156686,-0.034974795,0.02028403,-0.035889603,-0.029494239,-0.033109687,0.0062034396,-0.00024788783,0.03069907,0.041888706,0.00070889277,0.024725908,0.03132428,-0.013650156,-0.046084538,0.027282158,0.006740427,0.024452904,0.014467507,-0.043179236,0.04473806,0.0035749378,0.019528078,-0.005063601,-0.039237898,0.017344085,-0.0096802395,0.0037866938,0.021782054,0.044220865,0.01865551,0.064504504,-0.046758585,-0.009471728,-0.06890181,0.0039074,-0.08234605,-0.004888611,0.03526239,-0.0091476785,0.033249043,-0.021366024,-0.043605518,-0.016739434,-0.0010864856,0.019069592,-0.0621906,-0.026772024,2.9545967e-05,-0.020908918,-0.007998706,-0.06456559,-0.020789532,0.013190923,-0.019197054,-0.0220749,-0.011329705,0.02056938,-0.028671212,-0.0018970646,-0.0026669682,-0.005063452,-0.016164994,-0.02041346,0.007663192,0.017652478,0.056748804,0.002465767,-0.023319067,0.0132118175,-0.004575248,-0.03353912,-0.031617664,-0.005356612,0.020441784,0.04533824,-0.011782773,-0.020365812,-0.03277568,0.07353469,-0.041194327,0.031142773,-0.040746264,-0.039961595,0.017976703,-0.039130703,0.051420156,0.037178207,-0.0456742,-0.0045662913,-0.0575296,-0.019087018,0.0686742,-0.017651925,-0.013059684,0.03037635,0.03431341,0.049554773,0.035605717,0.002228142,0.044664353,-0.020848967,0.047231827,0.034299083,0.003914931,0.03524349,-0.025934713,-0.047436107,-0.052064866,0.05214882,0.029594447,-0.02027874,0.02368242,0.019027283,-0.0071771513,0.028215695,-0.004563977,-0.054644994,-0.038040113,-0.05926865,0.056967214,-0.008440965,-0.021433918,-0.013025128,-0.022772599,0.006269868,-0.011368677,-0.0012078001,0.05458588,-0.00929333,-0.034161605,0.009066562,-0.023354148,0.01888184,0.028075142,-0.0062598526,0.020337308,-0.02357893,0.049299125,0.022530735,-0.017851481,0.012594992,-0.021322675,0.057241015,0.01846427,-0.021281226,0.08570331,-0.024237592]', 'text-embedding-004', '2025-08-09T14:11:32.736111+00:00', '2025-08-17T12:13:54.532317+00:00', 'SPE2DS25T326V', '# SAM.gov

Skip to main content

![](https://sam.gov/sfe/assets/uswds/img/us_flag_small.png)

An official website of the United States government

Here’s how you know

Here’s how you know

You have 2 new alerts

Show / Hide Alerts

AVOID BioPreferred Reporting: Thursday - Saturday

Show Details  Aug 13, 2025
BioPreferred Reporting will transition to a modernized interface to improve the reporting experience.  For technical reasons, we cannot freeze or prevent reporting during this transition.

Users are cautioned to **NOT report** Biopreferred from **9:00 AM on Thursday 08/14 through 5:00 PM on Saturday 08/16**.  Any reported data may be lost.

Extended SAM Maintenance Window

Show Details  Aug 8, 2025
[SAM.gov](http://sam.gov/) will experience an extended period of maintenance Friday evening, August 15th, 2025. [SAM.gov](http://sam.gov/) sign-in will be disabled due to planned maintenance from 8 pm EDT on Friday, August 15th, 2025 until approximately 12 am on Saturday, August 16th, 2025.  Users of [SAM.gov](http://sam.gov/) will be unable to complete entity registrations and other processes that require sign-in during this window.  Thank you for your understanding.

See All Alerts

See All Alerts

[![SAM.gov](https://sam.gov/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/ "Home")

Menu

Close

- [Home](https://sam.gov/)
- [Search](https://sam.gov/search/)
- [Data Bank](https://sam.gov/reports/awards/standard)
- [Data Services](https://sam.gov/data-services)
- [Help](https://sam.gov/help)

- Sign In

## 404

## Page Not Found

Sorry, we couldn''t find that page on SAM.gov. Here are several suggestions to help you find what you’re looking for:

[Try again your site search](https://sam.gov/search)

[Return to the SAM.gov home page](https://sam.gov/)

Check out our Help page

If the problem persists or you can not still look up something, or to report a website issue, please [contact Federal Help Desk](https://fsd.gov/fsd-gov/home.do)

Go Back

Feedback

We welcome you to provide feedback on this site.

If you have a technical issue or need a question answered, please go to the [Federal Service Desk.](http://fsd.gov/)

Submit

Our Website

- [About This Site](https://sam.gov/about/this-site)
- [Our Community](https://interact.gsa.gov/group/integrated-award-environment-iae-industry-community)
- [Release Notes](https://www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)
- [System Alerts](https://sam.gov/alerts)

Our Partners

- [Acquisition.gov](https://acquisition.gov/)
- [USASpending.gov](https://usaspending.gov/)
- [Grants.gov](https://grants.gov/)
- [More Partners](https://sam.gov/about/partners)

Policies

- [Terms of Use](https://sam.gov/about/terms-of-use)
- [Privacy Policy](https://sam.gov/about/terms-of-use#privacy)
- [Restricted Data Use](https://sam.gov/about/terms-of-use#restricted)
- [Freedom of Information Act](https://www.gsa.gov/reference/freedom-of-information-act-foia)
- [Accessibility](https://sam.gov/about/accessibility)

Customer Service

- [Help](https://sam.gov/help)
- [Check Entity Status](https://sam.gov/content/status-tracker)
- [Federal Service Desk](https://www.fsd.gov/gsafsd_sp/?id=gsa_landing)
- [External Resources](https://sam.gov/about/external-resources)
- [Contact](https://sam.gov/about/contact)

Our Website

- [About This Site](https://sam.gov/about/this-site)
- [Our Community](https://interact.gsa.gov/group/integrated-award-environment-iae-industry-community)
- [Release Notes](https://www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)
- [System Alerts](https://sam.gov/alerts)

Our Partners

- [Acquisition.gov](https://acquisition.gov/)
- [USASpending.gov](https://usaspending.gov/)
- [Grants.gov](https://grants.gov/)
- [More Partners](https://sam.gov/about/partners)

Policies

- [Terms of Use](https://sam.gov/about/terms-of-use)
- [Privacy Policy](https://sam.gov/about/terms-of-use#privacy)
- [Restricted Data Use](https://sam.gov/about/terms-of-use#restricted)
- [Freedom of Information Act](https://www.gsa.gov/reference/freedom-of-information-act-foia)
- [Accessibility](https://sam.gov/about/accessibility)

Customer Service

- [Help](https://sam.gov/help)
- [Check Entity Status](https://sam.gov/content/status-tracker)
- [Federal Service Desk](https://www.fsd.gov/gsafsd_sp/?id=gsa_landing)
- [External Resources](https://sam.gov/about/external-resources)
- [Contact](https://sam.gov/about/contact)

[![GSA Logo](https://sam.gov/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)

WARNING

This is a U.S. General Services Administration Federal Government computer system that is **"FOR OFFICIAL USE ONLY."** This system is subject to monitoring. Individuals found performing unauthorized activities are subject to disciplinary action including criminal prosecution.


This system contains Controlled Unclassified Information (CUI). All individuals viewing, reproducing or disposing of this information are required to protect it in accordance with 32 CFR Part 2002 and GSA Order CIO 2103.2 CUI Policy.


SAM.gov

An official website of the U.S. General Services Administration

**Description:** SAM.gov The System for Award Management (SAM) is the Official U.S. Government system that consolidated the capabilities of CCR/FedReg, ORCA, and EPLS', 'Combined Synopsis/Solicitation', 'Combined Synopsis/Solicitation', NULL, '2025-09-10T00:00:00+00:00', true, 'SBA', 'Total Small Business Set-Aside (FAR 19.5)', NULL, NULL, NULL, '[{"fax": null, "type": "primary", "email": "DibbsBSM@dla.mil", "phone": null, "title": null, "fullName": "Questions regarding this solicitation should be emailed to the buyer listed in block 5 of the solicitation document which can be found under the Additional Information link.\nIf the Additional Information link does not work, please go to https://www.dibbs.bsm.dla.mil/Solicitations/ and type the solicitation number in the Global Search box.\n"}]', '{"zipcode": "19111", "city": "PHILADELPHIA", "countryCode": "USA", "state": "PA"}', '["339112"]', NULL, NULL, NULL, NULL, NULL, '''/)'':114,130,164,204,267,331,361,365,369,459,463,467 ''/about/accessibility)'':403,501 ''/about/contact)'':430,528 ''/about/external-resources)'':426,524 ''/about/partners)'':374,472 ''/about/terms-of-use#privacy)'':386,484 ''/about/terms-of-use#restricted)'':392,490 ''/about/terms-of-use)'':381,479 ''/about/this-site)'':340,438 ''/alerts)'':355,453 ''/content/status-tracker)'':415,513 ''/data-services)'':218 ''/fsd-gov/home.do)'':298 ''/group/integrated-award-environment-iae-industry-community)'':345,443 ''/gsafsd_sp/?id=gsa_landing)'':421,519 ''/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)'':350,448 ''/help)'':222,409,507 ''/reference/freedom-of-information-act-foia)'':399,497 ''/reports/awards/standard)'':213 ''/search)'':258 ''/search/)'':208 ''/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)'':533 ''/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/'':197 ''/sfe/assets/uswds/img/us_flag_small.png)'':13 ''00'':84,91 ''08/14'':88 ''08/16'':95 ''12'':152 ''13'':48 ''15th'':125,148 ''16th'':157 ''19.5'':647 ''2'':34 ''2002'':598 ''2025'':49,110,126,149,158 ''2103.2'':603 ''32'':595 ''404'':225 ''5'':90 ''65'':1 ''8'':109,142 ''9'':83 ''access'':400,498 ''accord'':593 ''acquisition.gov'':358,360,456,458 ''acquisition.gov/)'':359,457 ''act'':396,494 ''action'':567 ''activ'':562 ''administr'':541,615 ''alert'':36,39,190,193,352,450 ''answer'':321 ''approxim'':151 ''asid'':645 ''aug'':47,108 ''august'':124,147,156 ''avoid'':40 ''award'':621 ''back'':300 ''bank'':210 ''biopref'':41,50,81 ''blood'':3 ''blood-fluid'':2 ''busi'':642 ''cannot'':67 ''capabl'':633 ''caution'':77 ''ccr/fedreg'':635 ''cfr'':596 ''check'':268,410,508 ''cio'':602 ''close'':200 ''communiti'':342,440 ''complet'':169 ''comput'':544 ''consolid'':631 ''contact'':292,427,525 ''contain'':573 ''content'':10 ''control'':574 ''couldn'':231 ''crimin'':569 ''cui'':577,604 ''custom'':404,502 ''data'':98,209,214,388,486 ''descript'':616 ''desk'':295,328,418,516 ''detail'':46,107 ''disabl'':136 ''disciplinari'':566 ''dispos'':583 ''due'':137 ''edt'':144 ''entiti'':170,411,509 ''epl'':638 ''even'':123 ''experi'':62,116 ''extend'':102,118 ''extern'':422,520 ''far'':646 ''feder'':293,326,416,514,542 ''feedback'':301,307 ''find'':233,245 ''fluid'':4 ''found'':228,559 ''freedom'':393,491 ''freez'':68 ''friday'':122,146 ''fsd.gov'':297,330 ''fsd.gov/)'':329 ''fsd.gov/fsd-gov/home.do)'':296 ''general'':539,613 ''go'':299,323 ''govern'':21,543,628 ''grants.gov'':366,368,464,466 ''grants.gov/)'':367,465 ''gsa'':529,600 ''help'':219,243,271,294,406,504 ''hide'':38 ''home'':198,201,263 ''improv'':59 ''includ'':568 ''individu'':558,579 ''inform'':395,493,576,586 ''interact.gsa.gov'':344,442 ''interact.gsa.gov/group/integrated-award-environment-iae-industry-community)'':343,441 ''interfac'':57 ''issu'':290,316 ''know'':26,31 ''logo'':530 ''look'':249,282 ''lost'':101 ''main'':9 ''mainten'':104,121,140 ''manag'':622 ''may'':99 ''menu'':199 ''modern'':56 ''monitor'':557 ''need'':318 ''new'':35 ''note'':347,445 ''offici'':15,549,608,626 ''orca'':636 ''order'':601 ''page'':226,235,264,272 ''part'':597 ''partner'':357,371,455,469 ''perform'':560 ''period'':119 ''persist'':276 ''plan'':139 ''pleas'':291,322 ''pm'':92,143 ''polici'':375,383,473,481,605 ''prevent'':70 ''privaci'':382,480 ''problem'':275 ''process'':174 ''prosecut'':570 ''protect'':590 ''provid'':306 ''question'':320 ''re'':248 ''reason'':65 ''registr'':171 ''releas'':346,444 ''report'':42,51,61,71,80,97,287 ''reproduc'':581 ''requir'':176,588 ''resourc'':423,521 ''restrict'':387,485 ''return'':259 ''sam'':103,623 ''sam.gov'':6,12,111,113,127,129,161,163,194,196,203,207,212,217,221,237,257,262,266,339,354,373,380,385,391,402,408,414,425,429,437,452,471,478,483,489,500,506,512,523,527,532,606,617 ''sam.gov/)'':112,128,162,202,265 ''sam.gov/about/accessibility)'':401,499 ''sam.gov/about/contact)'':428,526 ''sam.gov/about/external-resources)'':424,522 ''sam.gov/about/partners)'':372,470 ''sam.gov/about/terms-of-use#privacy)'':384,482 ''sam.gov/about/terms-of-use#restricted)'':390,488 ''sam.gov/about/terms-of-use)'':379,477 ''sam.gov/about/this-site)'':338,436 ''sam.gov/alerts)'':353,451 ''sam.gov/content/status-tracker)'':413,511 ''sam.gov/data-services)'':216 ''sam.gov/help)'':220,407,505 ''sam.gov/reports/awards/standard)'':211 ''sam.gov/search)'':256 ''sam.gov/search/)'':206 ''sam.gov/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)'':531 ''sam.gov/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/'':195 ''sam.gov/sfe/assets/uswds/img/us_flag_small.png)'':11 ''saturday'':44,94,155 ''search'':205,255 ''see'':188,191 ''servic'':215,327,405,417,503,515,540,614 ''set'':644 ''set-asid'':643 ''sever'':240 ''show'':37,45,106 ''sign'':132,178,223 ''sign-in'':131,177 ''site'':254,310,337,435 ''skip'':7 ''small'':641 ''someth'':284 ''sorri'':229 ''spe2ds25t326v'':639 ''state'':20 ''status'':412,510 ''still'':281 ''subject'':555,564 ''submit'':332 ''suggest'':241 ''system'':351,449,545,553,572,619,629 ''technic'':64,315 ''term'':376,474 ''thank'':183 ''thursday'':43,87 ''total'':640 ''transit'':53,74 ''tri'':251 ''u.s'':538,612,627 ''unabl'':167 ''unauthor'':561 ''unclassifi'':575 ''understand'':187 ''unit'':19 ''usaspending.gov'':362,364,460,462 ''usaspending.gov/)'':363,461 ''use'':378,389,476,487,550 ''user'':75,159 ''view'':580 ''warmer'':5 ''warn'':534 ''websit'':16,289,334,432,609 ''welcom'':303 ''window'':105,182 ''www.fsd.gov'':349,420,447,518 ''www.fsd.gov/gsafsd_sp/?id=gsa_landing)'':419,517 ''www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)'':348,446 ''www.gsa.gov'':398,496 ''www.gsa.gov/reference/freedom-of-information-act-foia)'':397,495'),
-- ('faef44e0-6899-49c7-b70f-d2b7ef5bf506', '35e9aa64-6cd1-4ddd-94d5-dedbe1ce714e', 'f585d8e16dac4b92aa3a23d0dad6f5ae', 'https://sam.gov/opp/f585d8e16dac4b92aa3a23d0dad6f5ae/view', '67--CASE,PHOTOGRAPHIC E', '2025-07-30T00:00:00+00:00', '2025-08-11T00:00:00+00:00', NULL, 'USD', '{"type": "Combined Synopsis/Solicitation", "award": null, "links": [{"rel": "self", "href": "https://api.sam.gov/prod/opportunities/v2/search?noticeid=f585d8e16dac4b92aa3a23d0dad6f5ae&limit=1"}], "title": "67--CASE,PHOTOGRAPHIC E", "active": "Yes", "uiLink": "https://sam.gov/opp/f585d8e16dac4b92aa3a23d0dad6f5ae/view", "baseType": "Combined Synopsis/Solicitation", "noticeId": "f585d8e16dac4b92aa3a23d0dad6f5ae", "naicsCode": "332991", "naicsCodes": ["332991"], "postedDate": "2025-07-30", "archiveDate": "2025-09-10", "archiveType": "autocustom", "description": "https://api.sam.gov/prod/opportunities/v1/noticedesc?noticeid=f585d8e16dac4b92aa3a23d0dad6f5ae", "officeAddress": {"city": "PHILADELPHIA", "state": "PA", "zipcode": "19111-5096", "countryCode": "USA"}, "resourceLinks": null, "pointOfContact": [{"fax": null, "type": "primary", "email": "DibbsBSM@dla.mil", "phone": null, "title": null, "fullName": "Questions regarding this solicitation should be emailed to the buyer listed in block 5 of the solicitation document which can be found under the Additional Information link.\nIf the Additional Information link does not work, please go to https://www.dibbs.bsm.dla.mil/Solicitations/ and type the solicitation number in the Global Search box.\n"}], "typeOfSetAside": "SDVOSBC", "organizationType": "OFFICE", "responseDeadLine": "2025-08-11", "additionalInfoLink": null, "classificationCode": "67", "fullParentPathCode": "097.97AS.DLA TRP SUPT C&E.SPE8E9", "fullParentPathName": "DEPT OF DEFENSE.DEFENSE LOGISTICS AGENCY.TROOP SUPPORT CONSTRUCTION & EQUIPMENT.DLA TROOP SUPPORT", "placeOfPerformance": null, "solicitationNumber": "SPE8E925T3763", "typeOfSetAsideDescription": "Service-Disabled Veteran-Owned Small Business Set Aside"}', '[0.03518521,0.034518037,0.02818878,-0.05182707,0.05745566,0.04280911,0.020142077,0.021127114,-0.0087580625,0.019205747,-0.004012758,0.051747292,0.043815013,0.03181786,-0.014054332,-0.05584325,-0.008315725,0.034738585,-0.047688816,-0.00041488904,-0.04531714,-0.02735188,-0.01412242,-0.07140595,-0.011592785,0.049191948,-0.023421813,0.039651792,0.008948371,-0.071381226,-0.021353748,0.05400684,0.06018106,-0.011871217,0.0449867,0.019650912,-0.0033140997,-0.010766217,0.022122586,-0.0062443963,-0.07371484,-0.09484388,-0.014412171,0.036030103,-0.020896155,-0.030274969,0.07032901,0.0027340536,-0.058065973,0.005857152,0.057703834,0.05359132,-0.06317721,0.004850163,-0.071465254,-0.029916137,-0.036753796,-0.06635812,0.020034395,0.0064088167,0.0154101215,-0.026591104,-0.053384855,-0.008651768,0.034293167,0.008993207,-0.014792392,-0.038202908,-0.09147101,-0.03176443,-0.013371439,0.022061942,0.0024380733,0.010833387,0.0037798511,-0.0033862125,0.0029940133,-0.025009247,0.02559803,0.033466425,-0.04090009,0.02168049,0.040362865,0.049441714,-0.042925198,-0.018553406,-0.017006958,-0.053135015,-0.07029564,-0.008079494,0.07443474,0.019811086,-0.018181266,0.025728015,0.057294026,0.026875174,0.012568413,-0.07725301,0.028309302,0.06802514,-0.0896544,-0.028924724,0.004001503,0.021563118,0.050678015,-0.0041340995,-0.013529773,-0.018585745,-0.07662689,0.008444649,-0.022860393,0.033707693,0.024841994,0.020869927,0.02433061,0.025436692,0.000530728,-0.01830508,-0.060893346,-0.003883622,-0.006722024,0.00152587,-0.025042197,0.072979026,0.011141876,-0.011878842,-0.05046589,-0.035482474,-0.022838246,-0.0638052,-0.0077706524,-0.06636003,-0.018518444,0.013413645,-0.049779836,0.016161297,0.042181056,0.009242171,-0.001979661,0.005515075,-0.028624043,-0.020362716,-0.038351495,-0.02298359,-0.04576116,-0.071709104,0.017706636,0.05567017,0.00384844,-0.0321856,-0.017137364,0.031933203,0.052562036,-0.02654759,-0.03294699,-0.0053285616,0.051398885,-0.020886555,0.044336546,-0.004034612,0.05161447,0.01455391,0.041106183,0.020190168,-0.0031491183,-0.078469746,-0.03648785,-0.062280264,-0.0212674,0.017875548,-0.014823691,-0.028650595,-0.04510678,-0.010314991,-0.027376225,0.051429324,0.0050118803,0.024616754,-0.07135786,0.056763984,0.06322608,0.006459694,-0.029245824,-0.013826968,-0.033828195,0.046911024,-0.030797213,-0.0045852354,0.024533495,0.01963567,0.07071188,-0.011951256,-0.02112703,0.026900548,-0.013202873,0.017280405,0.03381625,-0.005444065,-0.0022886405,-0.07078306,-0.0018098225,0.002754029,-0.02397313,0.012208048,-0.018080588,0.0683493,-0.036102243,-0.0026033733,-0.0039329496,0.015805785,-0.026373766,-0.004038082,0.014726258,0.0035529758,-0.0062527433,0.015967978,0.023445152,0.023948625,0.053436887,-0.03309385,-0.0206135,-0.041434307,0.026775563,0.015881797,-0.002073295,-0.0047233817,-0.06672345,-0.038325917,0.07489824,-0.04783942,0.016529381,-0.011823671,-0.015797978,0.00340614,-0.014117862,0.052985232,0.016783802,-0.017805928,-0.005541763,0.0008222137,0.017831083,-0.011851928,0.044622116,-0.024329394,0.009726064,0.019984508,-0.014634975,0.03761003,-0.024558524,-0.022553539,0.03606953,-0.015161864,-0.08528193,0.03482699,-0.043383196,0.026881024,0.026246555,-0.024338083,-0.027419588,-0.036991112,0.006158092,-0.009744816,0.003047435,-0.047229435,-0.013850721,-0.06335362,-0.030597998,-0.03173393,0.03258669,-0.048246138,-0.014954178,0.0022749137,-0.024403006,0.014039158,-0.0720424,0.025951246,0.027776886,0.010563336,-0.040438652,-0.0299883,-0.042291235,-0.042097606,-0.057145216,-0.03982228,0.002119755,-0.050913405,0.0074741025,-0.037263144,0.025816096,-0.043561857,0.008734929,0.052069243,-9.516287e-05,-0.058056533,0.009492266,-0.00058997556,-0.016602919,0.053187072,-0.049922157,0.020117043,-0.022867795,0.0039701466,0.0019441647,-0.03737883,-0.019426987,-0.033722285,-0.041332398,-0.040147163,-0.019559262,0.034373876,0.030514142,0.022247575,0.014441825,-0.0231999,-0.015885795,0.004853233,-0.17085482,0.023705872,0.00693669,0.073241994,0.07302441,0.046313997,-0.06290529,0.024519071,0.078040764,-0.024428869,0.013348637,-0.044879984,0.03506185,0.011727862,-0.0025996065,0.015110553,0.0006537844,-0.021237193,0.010053583,0.042459596,-0.018183792,-0.035560038,0.04400587,-0.003322661,0.049064077,-0.0049823793,0.030091306,0.01715977,-0.029438213,0.017600795,0.044120703,-0.020442808,0.09005558,-0.035650115,0.032726273,0.048445664,0.013514492,0.023192732,-0.013377151,0.0053537632,0.065959044,0.050839182,0.01877406,0.010892873,0.0003261888,0.015883679,0.006097678,0.026599629,0.011576191,-0.024909269,0.033544138,0.03443152,0.009519189,-0.008827038,-0.0024384472,0.0012462551,-0.007631395,0.018022759,-0.05691728,-0.026028546,-0.012126038,0.011080272,0.02320079,-0.018502597,0.012200569,0.049045462,-0.017818747,0.020579033,0.030809097,0.02131472,-0.058969066,-0.004096956,-0.03666111,0.03093843,-0.034530386,-0.012902836,0.013253925,-0.0077516036,0.057509735,0.005777628,0.012490746,0.048807472,0.03770925,0.01171334,-0.025294749,0.012374835,0.08409092,-0.020033134,0.05447096,-0.049313787,0.038973913,0.04560076,-0.003972305,0.017238582,0.01044794,0.04640344,-0.013858963,0.005694422,-0.025772952,-0.01612272,0.012371556,0.020466544,0.03258406,0.045204706,0.033627093,0.023378141,0.058320757,-0.00044394555,-0.036699582,-0.0409524,0.005152776,-0.036524564,-0.029701974,-0.02337655,0.012350618,0.05614607,0.048000403,-0.005170573,0.05320859,0.007854046,0.02594004,0.007032396,-0.024817461,0.03282572,0.017998062,0.014887397,-0.04548231,0.004133212,-0.0036722778,0.027015777,0.030470716,0.0431734,-0.022353468,-0.03726932,0.021259,-0.005995244,0.04022433,-0.049655557,-0.08601702,0.02178296,0.055118535,-0.0042131203,0.032485448,0.026843406,-0.025508998,-0.023727484,0.010443322,0.03131603,0.016238479,-0.033868123,-0.031057766,0.048714034,0.019506168,0.06288906,0.03830361,0.0053735008,0.06454039,0.011753279,-0.09447159,0.021196827,0.025640815,0.049663186,0.014103706,-0.013293717,-0.024859404,0.005647029,-0.0022159927,-0.010304376,0.09150232,-0.024678264,0.009706879,-0.004340316,-0.030943144,-0.01141076,0.005008313,0.041556362,-0.039237898,-0.04759524,0.036000486,-0.049427275,0.04866496,0.008922351,0.012329629,0.08325463,0.05303768,0.04496153,0.003106349,-0.021568315,-0.027693281,0.07639524,-0.05110253,0.030781493,0.016656518,0.05136967,0.008136,-0.0100442385,-0.014442731,-0.004021989,-0.0028673934,0.04293695,-0.00091317185,0.0007529524,-0.019862015,0.05875456,0.034236573,-0.016441409,0.0213042,-0.020427696,0.018436423,-0.019551136,0.01456598,-0.07456204,0.044264406,-0.0066427784,-0.04441071,0.033075098,0.049174998,0.02060623,0.01587199,0.08666018,-0.008665045,0.008960733,0.0018992345,-0.014690754,0.040720854,0.011121465,0.051906195,0.038930032,-0.008323588,0.011201878,0.01147348,-0.008789044,0.0017897955,0.02723489,0.03117745,-0.004379618,-0.0108106965,0.04489371,0.053160932,-0.0056903735,0.0604807,0.015536461,-0.115391865,0.010728771,0.019319218,-0.064615645,-0.0029665707,-0.025493184,-0.04656054,-0.014978387,-0.041056085,0.044850647,-0.014387669,0.0130964555,0.013435697,0.0487703,0.038751643,-0.021608075,0.018839756,-0.055204242,-0.03608822,-0.02833499,-0.009816743,0.029636303,-0.035205003,0.004546546,0.024512189,-0.02387093,0.043341074,-0.06932164,0.0274058,-0.027041469,0.010762865,0.045493007,0.014993042,0.028597265,0.03133872,-0.051595997,0.02967593,0.019016275,-0.022231176,-0.047908682,0.0070916554,0.0243117,-0.011496105,-0.04186723,-0.009582418,-0.044145186,-0.055963174,-0.07658611,-0.041046135,-0.08868027,0.005457436,-0.0010454103,-0.016320338,-0.014863212,-0.012034793,-0.076784715,-0.034888286,0.028619936,-0.034197588,-0.0077135176,0.03573514,0.022586226,0.034762397,-0.022558214,-0.009514732,-0.030297974,-0.019285211,0.013813745,-0.016749755,0.005608806,0.057060864,0.041067753,-0.0044140643,0.019077767,0.04351659,-0.014563267,-0.01042891,0.057586193,-0.043636944,0.021652084,0.045352083,-0.053278733,-0.0035095226,0.057279967,0.059957456,-0.06797947,-0.021247292,0.063300416,0.008247202,0.021848483,0.0029160148,0.0737463,-0.028314212,0.07491949,-0.010248429,-0.0014674098,-0.054524075,-0.03077065,0.0029385881,-0.029079206,-0.0171985,0.04562031,0.020857444,-0.000538723,-0.062404078,-0.033334453,-0.06038676,-0.0284898,-0.022191213,-0.009614412,-0.03531464,-0.023482569,-0.00498097,-0.037587952,-0.036201283,0.029889742,-0.007244999,-0.058388624,-0.0045537394,-0.006965889,-0.022749277,-0.012947065,-0.002347438,-0.00038466413,0.011093762,-0.04098135,0.006137159,0.017019898,-0.00036678684,-0.009653143,0.027450573,0.017439455,-0.016304716,-0.0504601,-0.041468333,-0.044870146,-0.019301277,0.035373136,-0.06412522,-0.009065577,0.02133021,0.029235033,-0.005136194,0.04576393,-0.062083106,-0.071824625,0.020222697,0.01073012,0.040946674,0.011866504,-0.028180946,-0.0028986095,-0.035761192,-0.0072100824,0.01613248,0.007760131,0.010374378,0.018012723,0.06758142,0.039172642,0.07475764,0.0044100177,0.0507679,-0.055732094,0.077651136,0.054281507,-0.0015287822,0.004059753,-0.060052276,-0.006227631,-0.015486813,0.024986167,0.06671781,0.025160844,0.026094103,0.04907096,-0.053146556,-0.0016706854,0.024313744,-0.027884474,0.01335819,-0.019072568,0.03621842,0.018493855,-0.012374077,0.039248046,-0.023684332,0.036760185,0.0070562284,-0.021064065,0.018349437,-0.05967937,-0.04346661,-0.010384449,0.0051629865,0.021243103,-0.005088452,-0.021082358,0.010851054,-0.04448173,0.039283495,0.018106995,0.007658517,0.0675693,-0.035955083,0.022091739,-0.010730032,-0.009700386,0.018469436,-0.029226787]', 'text-embedding-004', '2025-07-30T11:00:27.853212+00:00', '2025-08-17T12:13:54.532317+00:00', 'SPE8E925T3763', '# SAM.gov

Skip to main content

![](https://sam.gov/sfe/assets/uswds/img/us_flag_small.png)

An official website of the United States government

Here’s how you know

Here’s how you know

You have 2 new alerts

Show / Hide Alerts

AVOID BioPreferred Reporting: Thursday - Saturday

Show Details  Aug 13, 2025
BioPreferred Reporting will transition to a modernized interface to improve the reporting experience.  For technical reasons, we cannot freeze or prevent reporting during this transition.

Users are cautioned to **NOT report** Biopreferred from **9:00 AM on Thursday 08/14 through 5:00 PM on Saturday 08/16**.  Any reported data may be lost.

Extended SAM Maintenance Window

Show Details  Aug 8, 2025
[SAM.gov](http://sam.gov/) will experience an extended period of maintenance Friday evening, August 15th, 2025. [SAM.gov](http://sam.gov/) sign-in will be disabled due to planned maintenance from 8 pm EDT on Friday, August 15th, 2025 until approximately 12 am on Saturday, August 16th, 2025.  Users of [SAM.gov](http://sam.gov/) will be unable to complete entity registrations and other processes that require sign-in during this window.  Thank you for your understanding.

See All Alerts

See All Alerts

[![SAM.gov](https://sam.gov/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/ "Home")

Menu

Close

- [Home](https://sam.gov/)
- [Search](https://sam.gov/search/)
- [Data Bank](https://sam.gov/reports/awards/standard)
- [Data Services](https://sam.gov/data-services)
- [Help](https://sam.gov/help)

- Sign In

Feedback

We welcome you to provide feedback on this site.

If you have a technical issue or need a question answered, please go to the [Federal Service Desk.](http://fsd.gov/)

Submit

Our Website

- [About This Site](https://sam.gov/about/this-site)
- [Our Community](https://interact.gsa.gov/group/integrated-award-environment-iae-industry-community)
- [Release Notes](https://www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)
- [System Alerts](https://sam.gov/alerts)

Our Partners

- [Acquisition.gov](https://acquisition.gov/)
- [USASpending.gov](https://usaspending.gov/)
- [Grants.gov](https://grants.gov/)
- [More Partners](https://sam.gov/about/partners)

Policies

- [Terms of Use](https://sam.gov/about/terms-of-use)
- [Privacy Policy](https://sam.gov/about/terms-of-use#privacy)
- [Restricted Data Use](https://sam.gov/about/terms-of-use#restricted)
- [Freedom of Information Act](https://www.gsa.gov/reference/freedom-of-information-act-foia)
- [Accessibility](https://sam.gov/about/accessibility)

Customer Service

- [Help](https://sam.gov/help)
- [Check Entity Status](https://sam.gov/content/status-tracker)
- [Federal Service Desk](https://www.fsd.gov/gsafsd_sp/?id=gsa_landing)
- [External Resources](https://sam.gov/about/external-resources)
- [Contact](https://sam.gov/about/contact)

Our Website

- [About This Site](https://sam.gov/about/this-site)
- [Our Community](https://interact.gsa.gov/group/integrated-award-environment-iae-industry-community)
- [Release Notes](https://www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)
- [System Alerts](https://sam.gov/alerts)

Our Partners

- [Acquisition.gov](https://acquisition.gov/)
- [USASpending.gov](https://usaspending.gov/)
- [Grants.gov](https://grants.gov/)
- [More Partners](https://sam.gov/about/partners)

Policies

- [Terms of Use](https://sam.gov/about/terms-of-use)
- [Privacy Policy](https://sam.gov/about/terms-of-use#privacy)
- [Restricted Data Use](https://sam.gov/about/terms-of-use#restricted)
- [Freedom of Information Act](https://www.gsa.gov/reference/freedom-of-information-act-foia)
- [Accessibility](https://sam.gov/about/accessibility)

Customer Service

- [Help](https://sam.gov/help)
- [Check Entity Status](https://sam.gov/content/status-tracker)
- [Federal Service Desk](https://www.fsd.gov/gsafsd_sp/?id=gsa_landing)
- [External Resources](https://sam.gov/about/external-resources)
- [Contact](https://sam.gov/about/contact)

[![GSA Logo](https://sam.gov/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)

WARNING

This is a U.S. General Services Administration Federal Government computer system that is **"FOR OFFICIAL USE ONLY."** This system is subject to monitoring. Individuals found performing unauthorized activities are subject to disciplinary action including criminal prosecution.


This system contains Controlled Unclassified Information (CUI). All individuals viewing, reproducing or disposing of this information are required to protect it in accordance with 32 CFR Part 2002 and GSA Order CIO 2103.2 CUI Policy.


SAM.gov

An official website of the U.S. General Services Administration

**Description:** SAM.gov The System for Award Management (SAM) is the Official U.S. Government system that consolidated the capabilities of CCR/FedReg, ORCA, and EPLS', 'Combined Synopsis/Solicitation', 'Combined Synopsis/Solicitation', NULL, NULL, true, NULL, NULL, NULL, NULL, NULL, '[{''fax'': None, ''type'': ''primary'', ''email'': ''DibbsBSM@dla.mil'', ''phone'': None, ''title'': None, ''fullName'': ''Questions regarding this solicitation should be emailed to the buyer listed in block 5 of the solicitation document which can be found under the Additional Information link.\nIf the Additional Information link does not work, please go to https://www.dibbs.bsm.dla.mil/Solicitations/ and type the solicitation number in the Global Search box.\n''}]', '{''city'': ''PHILADELPHIA'', ''state'': ''PA'', ''zipcode'': ''19111-5096'', ''countryCode'': ''USA''}', '["332991"]', NULL, NULL, NULL, NULL, NULL, '''/)'':113,129,163,203,254,284,288,292,382,386,390 ''/about/accessibility)'':326,424 ''/about/contact)'':353,451 ''/about/external-resources)'':349,447 ''/about/partners)'':297,395 ''/about/terms-of-use#privacy)'':309,407 ''/about/terms-of-use#restricted)'':315,413 ''/about/terms-of-use)'':304,402 ''/about/this-site)'':263,361 ''/alerts)'':278,376 ''/content/status-tracker)'':338,436 ''/data-services)'':217 ''/group/integrated-award-environment-iae-industry-community)'':268,366 ''/gsafsd_sp/?id=gsa_landing)'':344,442 ''/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)'':273,371 ''/help)'':221,332,430 ''/reference/freedom-of-information-act-foia)'':322,420 ''/reports/awards/standard)'':212 ''/search/)'':207 ''/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)'':456 ''/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/'':196 ''/sfe/assets/uswds/img/us_flag_small.png)'':12 ''00'':83,90 ''08/14'':87 ''08/16'':94 ''12'':151 ''13'':47 ''15th'':124,147 ''16th'':156 ''2'':33 ''2002'':521 ''2025'':48,109,125,148,157 ''2103.2'':526 ''32'':518 ''5'':89 ''67'':1 ''8'':108,141 ''9'':82 ''access'':323,421 ''accord'':516 ''acquisition.gov'':281,283,379,381 ''acquisition.gov/)'':282,380 ''act'':319,417 ''action'':490 ''activ'':485 ''administr'':464,538 ''alert'':35,38,189,192,275,373 ''answer'':244 ''approxim'':150 ''aug'':46,107 ''august'':123,146,155 ''avoid'':39 ''award'':544 ''bank'':209 ''biopref'':40,49,80 ''cannot'':66 ''capabl'':556 ''case'':2 ''caution'':76 ''ccr/fedreg'':558 ''cfr'':519 ''check'':333,431 ''cio'':525 ''close'':199 ''communiti'':265,363 ''complet'':168 ''comput'':467 ''consolid'':554 ''contact'':350,448 ''contain'':496 ''content'':9 ''control'':497 ''crimin'':492 ''cui'':500,527 ''custom'':327,425 ''data'':97,208,213,311,409 ''descript'':539 ''desk'':251,341,439 ''detail'':45,106 ''disabl'':135 ''disciplinari'':489 ''dispos'':506 ''due'':136 ''e'':4 ''edt'':143 ''entiti'':169,334,432 ''epl'':561 ''even'':122 ''experi'':61,115 ''extend'':101,117 ''extern'':345,443 ''feder'':249,339,437,465 ''feedback'':224,230 ''found'':482 ''freedom'':316,414 ''freez'':67 ''friday'':121,145 ''fsd.gov'':253 ''fsd.gov/)'':252 ''general'':462,536 ''go'':246 ''govern'':20,466,551 ''grants.gov'':289,291,387,389 ''grants.gov/)'':290,388 ''gsa'':452,523 ''help'':218,329,427 ''hide'':37 ''home'':197,200 ''improv'':58 ''includ'':491 ''individu'':481,502 ''inform'':318,416,499,509 ''interact.gsa.gov'':267,365 ''interact.gsa.gov/group/integrated-award-environment-iae-industry-community)'':266,364 ''interfac'':56 ''issu'':239 ''know'':25,30 ''logo'':453 ''lost'':100 ''main'':8 ''mainten'':103,120,139 ''manag'':545 ''may'':98 ''menu'':198 ''modern'':55 ''monitor'':480 ''need'':241 ''new'':34 ''note'':270,368 ''offici'':14,472,531,549 ''orca'':559 ''order'':524 ''part'':520 ''partner'':280,294,378,392 ''perform'':483 ''period'':118 ''photograph'':3 ''plan'':138 ''pleas'':245 ''pm'':91,142 ''polici'':298,306,396,404,528 ''prevent'':69 ''privaci'':305,403 ''process'':173 ''prosecut'':493 ''protect'':513 ''provid'':229 ''question'':243 ''reason'':64 ''registr'':170 ''releas'':269,367 ''report'':41,50,60,70,79,96 ''reproduc'':504 ''requir'':175,511 ''resourc'':346,444 ''restrict'':310,408 ''sam'':102,546 ''sam.gov'':5,11,110,112,126,128,160,162,193,195,202,206,211,216,220,262,277,296,303,308,314,325,331,337,348,352,360,375,394,401,406,412,423,429,435,446,450,455,529,540 ''sam.gov/)'':111,127,161,201 ''sam.gov/about/accessibility)'':324,422 ''sam.gov/about/contact)'':351,449 ''sam.gov/about/external-resources)'':347,445 ''sam.gov/about/partners)'':295,393 ''sam.gov/about/terms-of-use#privacy)'':307,405 ''sam.gov/about/terms-of-use#restricted)'':313,411 ''sam.gov/about/terms-of-use)'':302,400 ''sam.gov/about/this-site)'':261,359 ''sam.gov/alerts)'':276,374 ''sam.gov/content/status-tracker)'':336,434 ''sam.gov/data-services)'':215 ''sam.gov/help)'':219,330,428 ''sam.gov/reports/awards/standard)'':210 ''sam.gov/search/)'':205 ''sam.gov/sfe/assets/img/logo-gsa.svg)](https://www.gsa.gov/)'':454 ''sam.gov/sfe/assets/img/trademark-logo-sam.svg)](https://sam.gov/'':194 ''sam.gov/sfe/assets/uswds/img/us_flag_small.png)'':10 ''saturday'':43,93,154 ''search'':204 ''see'':187,190 ''servic'':214,250,328,340,426,438,463,537 ''show'':36,44,105 ''sign'':131,177,222 ''sign-in'':130,176 ''site'':233,260,358 ''skip'':6 ''spe8e925t3763'':562 ''state'':19 ''status'':335,433 ''subject'':478,487 ''submit'':255 ''system'':274,372,468,476,495,542,552 ''technic'':63,238 ''term'':299,397 ''thank'':182 ''thursday'':42,86 ''transit'':52,73 ''u.s'':461,535,550 ''unabl'':166 ''unauthor'':484 ''unclassifi'':498 ''understand'':186 ''unit'':18 ''usaspending.gov'':285,287,383,385 ''usaspending.gov/)'':286,384 ''use'':301,312,399,410,473 ''user'':74,158 ''view'':503 ''warn'':457 ''websit'':15,257,355,532 ''welcom'':226 ''window'':104,181 ''www.fsd.gov'':272,343,370,441 ''www.fsd.gov/gsafsd_sp/?id=gsa_landing)'':342,440 ''www.fsd.gov/gsafsd_sp?id=kb_category&kb_category=ccf4380a1ba67410fe314000f54bcb16&kb_id=f66d8e6cdb76d4100d73f81d0f9619c)'':271,369 ''www.gsa.gov'':321,419 ''www.gsa.gov/reference/freedom-of-information-act-foia)'':320,418')
;

-- Sample data for authorities (16 total records)
-- INSERT INTO public.authorities VALUES
-- ('a258e0b5-4626-4f7f-bf15-54c0ec162a7d', 'DEPT OF DEFENSE.DEFENSE INFORMATION SYSTEMS AGENCY (DISA).DISA/DITCO EUROPE', 'Federal', '2025-07-30T11:00:26.217898+00:00', '2025-07-30T11:00:26.217898+00:00', NULL, NULL, NULL),
-- ('35e9aa64-6cd1-4ddd-94d5-dedbe1ce714e', 'DEPT OF DEFENSE.DEFENSE LOGISTICS AGENCY.TROOP SUPPORT CONSTRUCTION & EQUIPMENT.DLA TROOP SUPPORT', 'Federal', '2025-07-30T11:00:27.62463+00:00', '2025-07-30T11:00:27.62463+00:00', NULL, NULL, NULL),
-- ('f96e4a30-3661-43e1-926f-b8fb5af9d060', 'DEPT OF DEFENSE.DEPT OF THE NAVY.NAVSUP.NAVSUP WEAPON SYSTEMS SUPPORT.NAVSUP WSS PHILADELPHIA.NAVSUP WEAPON SYSTEMS SUPPORT', 'Federal', '2025-07-30T11:00:28.651659+00:00', '2025-07-30T11:00:28.651659+00:00', NULL, NULL, NULL)
;

-- Sample data for companies (3 total records)
-- INSERT INTO public.companies VALUES
-- ('c21f8024-7553-4b6a-854b-ca5e50db2e0e', '6152ffc7-a7ed-4404-a7d5-c5a82b35f3a5', 'Clean sweep hydroblasting', '2025-07-31T15:53:36.319654+00:00', '2025-07-31T16:11:31.344692+00:00', 'www.hopguides.comu', NULL, NULL),
-- ('b20c8109-105f-44bd-8f86-b9e135d4853e', 'f5906f12-cec9-460b-99f6-1af8b9978f6a', 'Energosol', '2025-08-08T13:57:38.45641+00:00', '2025-08-08T13:57:38.45641+00:00', 'https://energosol.si/', NULL, NULL),
-- ('57313fec-3cbb-4ed1-965b-2f0319516f83', 'bcb77386-100f-43e4-8d80-fd4d0c309ed8', 'Clean sweep hydroblasting llc', '2025-08-06T08:16:16.764983+00:00', '2025-08-09T14:23:03.270866+00:00', 'https://cleansweephydroblasting.com/', NULL, NULL)
;

-- Sample data for company_capabilities (107 total records)
-- INSERT INTO public.company_capabilities VALUES
-- ('7a6e72fa-ec56-4166-99fa-468cab611613', 'c21f8024-7553-4b6a-854b-ca5e50db2e0e', 'Jetstream 4200 blasters', 'equipment', '[-0.02037513,-0.033351254,-0.019851781,-0.010925597,0.02891011,-0.04089472,0.030167082,0.02885865,-0.006072089,0.01601529,-0.039085947,0.04435841,0.010729507,0.037004463,-0.024303183,-0.005767541,0.027208397,-0.06704031,-0.07522005,-0.051740624,0.025683599,-0.00508568,-0.0074678785,-0.017160058,-0.027028624,0.0012875398,0.058949176,0.0015223606,-0.087169,-0.0031255917,-0.019427331,-0.013608751,-2.483611e-05,-0.071217395,0.03787793,0.0041693263,-0.004363023,0.022227854,0.033041406,0.03660088,-0.040381808,-0.06064243,0.0563386,0.047670648,0.012539478,-0.011848334,0.0052705505,-0.054099772,-0.038826592,0.034689844,0.022378381,0.03816431,-0.022144446,0.011880738,-0.017532194,-0.0036084352,-0.017375126,0.051005386,-0.026916567,-0.007139915,0.031175265,-0.0112267975,-0.0054053473,0.028220177,-0.026803752,-0.056123823,0.041887656,0.030133754,-0.02393617,-0.030478325,0.03165056,0.089090064,0.012133445,0.020012762,-0.0048688934,-0.025595745,0.020625446,-0.001211726,0.027552713,0.058472622,0.03602928,-0.02840252,0.10106622,0.018047135,0.04500076,-0.0273641,0.06318164,-0.08868638,-0.058714945,-0.027666675,0.0916076,-0.012558432,0.015688574,0.03724406,0.03552929,-0.040777653,-0.03620336,-0.06442616,0.042014595,0.023043282,-0.0054789037,-0.031103369,-0.023400914,-0.011828695,0.03864271,0.05998863,-0.0058857403,0.042521387,0.01802104,0.02916715,-0.024412405,-0.033792354,0.05723116,0.010537657,-0.048049208,-0.03144006,-0.060132824,0.024278188,-0.037335057,-0.026731405,-0.021902235,0.06438637,-0.008763746,0.028972745,-0.03144283,0.060498137,-0.0059332056,-0.003265075,-0.043666467,0.038867824,0.057748806,-0.04643117,0.0026329223,0.05596354,-0.010980802,-0.066470124,0.09598511,0.0042217546,-0.0303395,-0.024866419,0.054470234,-0.021285435,0.028511995,-0.059442937,-0.044193428,0.042169083,-0.009127979,-0.01904877,-0.030012311,-0.011859224,-0.0011025469,-0.09750126,-0.034880184,-0.043471385,-0.0254394,-0.068157814,-0.017606594,-0.042710133,0.052456215,-0.011115124,0.060438022,0.007533932,0.016582383,0.0071314485,-0.016621232,-0.058366686,-0.02852033,0.025109814,-0.01644105,-0.025740303,-0.03812183,0.014240054,0.00504109,-0.016489059,0.052219708,0.01024137,-0.088616736,-0.051712185,0.017948112,-0.0039154743,0.025345853,0.021075523,-0.0024607482,0.039560936,0.0006063431,0.008411758,-0.0027685114,0.022621082,0.0701463,0.01676578,-0.023008835,-0.03448939,0.03963147,0.080899835,-0.0328378,-0.004455078,0.01755941,0.03393534,0.077322535,-0.028394435,0.001454513,0.030884765,-0.0064065265,0.0044729183,-0.04096343,-0.030889157,-0.05998101,-0.12223906,0.012358394,0.0041107475,0.06379792,0.03999371,-0.029325914,0.008646569,0.057211794,-0.058352925,0.058621943,0.013639147,-0.0020371627,0.013638717,0.11073965,-0.03754031,0.028171165,0.007869926,0.0041803117,-0.0050740177,-0.08361008,-0.018558564,-0.04975278,-0.037545744,-0.034615576,0.007026673,-0.0048461296,-0.012356927,0.034722205,-0.016288172,0.026286228,0.017181046,0.012195936,0.08593233,0.018545253,-0.005815969,0.06593256,-0.033531126,-0.011655488,-0.08315581,0.048732337,0.010284737,0.022358969,-0.049296707,0.018467234,-0.020888194,0.047570817,0.028671533,-0.01813817,-0.017818557,0.04201999,-0.029544659,0.006807636,-0.015646039,0.021304816,0.024219384,-0.059583407,-0.0157289,-0.056503113,-0.04973772,-0.005527016,0.0076405834,0.040994737,-0.019722844,0.0068126754,0.010849187,-0.040557228,-0.04050128,-0.01814289,0.057492334,-0.05472507,0.027006034,-0.013615394,-0.03021674,-0.008518242,0.046396963,0.031445887,-0.031020256,0.03348741,-0.08043506,-0.012775118,0.0053384784,0.066722475,0.0076860953,0.03554969,-0.023139348,-0.011077147,0.018839289,0.02042624,-0.023790363,-0.0037215508,0.04752427,0.013162795,-0.02425134,-0.0024596613,0.04502432,0.04498595,-0.02978651,-0.0057370774,-0.031075994,0.0026574219,0.00413007,-0.042409435,-0.0019801338,0.021340655,0.016580487,-0.025832422,-0.006779193,0.021413373,0.016651731,-0.088692084,0.010664132,0.0036468569,0.016928868,-0.01861075,0.0013139382,-0.04168582,-0.01695411,0.030976567,0.0058885636,0.03494575,-0.029138189,0.01754364,0.0026528973,0.015070897,0.0077858856,-0.04295428,-0.03313245,0.047172472,0.09092,-0.04486024,0.0020417334,0.0001789596,-0.0022834577,0.057552014,-0.013924697,-0.0066709514,-0.013407236,0.008077908,-0.0123427,0.035738353,0.004207807,-0.019993808,0.043108042,0.03464587,0.022588834,-0.003292097,-0.028088465,-0.01258476,0.02614406,-0.004992229,0.0077678,-0.00074222754,0.009581815,-0.0023062397,-0.018199323,-0.03716325,0.036350314,0.065576136,0.013242017,-0.003042008,0.029326938,-0.025453674,-0.06417954,-0.07579162,-0.0031969908,0.00591757,-0.037672825,0.030791687,-0.009332147,-0.021125836,0.051062677,0.01549278,-0.0096832635,0.034041766,-0.025260773,-0.035187405,0.026588826,0.03176152,0.10054346,-0.021840436,-0.024197917,-0.023924751,-0.0072489385,0.047873836,0.008112332,0.031636223,0.03946093,-0.055711363,-0.019913733,-0.0057351445,0.08321336,-0.011018538,0.029577868,-0.011440267,-0.019572468,-0.0029372508,-0.059516072,-0.04478031,-0.015986511,-0.0024221241,-0.010752002,0.017344538,0.033424374,-0.0020364928,-0.017304968,0.02117404,0.03821233,0.019504061,-0.035828073,0.084733814,-0.018196527,-0.06096628,-0.038890168,-0.027674982,0.05172205,-0.04513996,0.0012814972,0.00619826,-0.08485243,0.028773682,0.0050346036,0.009681494,0.009620706,0.0047928053,0.084871255,-0.011365679,0.015656058,0.047777735,0.04165554,-0.009332971,-0.015026157,-0.017337343,-0.016777417,0.017704803,0.028645808,0.065597996,0.017250389,-0.04679487,0.036334753,0.008371271,-0.057568744,-0.010009704,0.02555938,0.05706513,0.040648796,0.0019846149,0.005266388,-0.015551093,0.016793553,-0.0028419476,-0.021824865,0.025646321,0.0006403971,-0.05851959,-0.0831373,-0.010064406,0.06389866,0.027118439,0.049131375,-0.05937359,0.04429992,0.014279018,0.064079255,0.04698651,0.03577853,0.0018480988,0.028386122,-0.015762324,-0.0035217612,0.014402215,-0.04282861,-0.039384823,-0.022228055,-0.032717157,0.028517332,-0.009158862,0.03380214,0.037806544,0.001293846,-0.022922529,0.0337981,-0.003763615,0.0025613513,0.044601433,0.04739258,0.009167604,-0.03724614,-0.012072719,-0.031660553,0.02871707,-0.005980862,-0.009503908,0.08393387,0.08938363,-0.013972407,0.007675888,-0.061126865,-0.042523604,0.047493238,-0.017160589,0.01522549,-0.003171215,0.005626716,0.016921999,-0.019957002,-0.028606307,-0.01514881,0.006287182,0.041174315,-0.04171385,-0.025204016,-0.031547848,-0.062306497,0.0036734121,-0.07128723,0.0056956406,-0.051540293,0.007920625,-0.023812529,-0.022369115,0.09174611,0.04265591,0.06783894,-0.031532098,0.010360286,0.008461112,0.033940446,0.07454556,0.041876346,0.020365182,0.04244812,-0.03491658,0.014381944,-0.023494883,-0.06628119,0.020646457,-0.013063288,0.037917163,-0.030976003,0.0451662,0.025199171,-0.023581382,0.010920873,-0.03124003,0.0037387395,-0.031166464,0.005852875,0.010267614,-0.006512597,0.0059447438,0.0050111567,0.02131957,0.054278415,0.03477179,-0.04095747,-0.013687395,0.015885055,-0.03049312,0.004631829,0.008617748,0.096691236,-0.0038921474,0.0035160074,-0.04252488,0.011756318,-0.03293194,0.004631755,0.028271344,-0.015779715,-0.03979508,0.043362524,0.051538818,-0.011468309,0.0012494746,0.034273084,0.030802758,-0.021843633,0.019192202,0.049111076,0.0307168,-0.006353429,0.0014146621,-0.044531245,-0.01603585,-0.05011996,-0.005577445,-0.031004673,-0.015606813,-0.032677718,0.025328467,0.043901984,-0.0033675428,0.0006863811,-0.06535004,0.05410218,0.023185322,0.015153327,-0.059478298,0.0321755,0.033221293,-0.064027935,0.035001975,0.016060418,-0.00794662,0.025338903,-0.015422199,-0.04694034,0.02359726,-0.04848985,-0.04636549,-0.081441954,-0.0027622308,-0.053659033,-0.03216502,-0.034370247,0.041341826,0.0048040254,0.0060346792,-0.0039386367,-0.000575764,-0.030405914,-0.026304964,-0.007469601,-0.007814632,0.00817589,-0.0032518394,-0.00043130803,-0.033152584,-0.0019502852,0.043361172,0.025414487,-0.010890608,0.04550112,0.004925017,0.03615056,0.02938764,0.023108875,-0.075863935,0.0062827743,0.072802894,0.009290277,-0.030752808,0.013932298,-0.044988494,0.030271245,-0.06899724,-0.012706282,-0.07701866,0.030870596,-0.04782313,0.0356525,-0.01424877,-0.016655028,0.041193493,-0.0028342628,0.036671918,0.022000844,0.00775718,0.05737366,-0.0384999,-0.0108979,-0.012089093,-0.042756375,0.015082208,-0.017552305,0.004281815,-0.05123449,-0.008540671,-0.0034564615,0.034740154,0.0330382,0.0111315185,0.02185955,0.012554598,-0.0022980073,-0.059344396,0.031708438,-0.008651889,0.009010799,-0.036593713,0.011038896,0.029992208,0.046729505,0.02973684,0.012401899,-0.026017468,0.036017265,0.00055800873,0.027051473,-0.016373765,0.03238241,-0.037410274,-0.010383231,0.046912413,0.008649346,-0.05029611,-0.04399267,0.008816237,0.0016073684,0.047369532,0.07619955,-0.06241284,-0.019229293,-0.053752225,0.012078344,0.017918307,0.009117963,-0.037940875,0.052268967,-0.033523675,-0.016328026,0.072881006,-0.008262239,-0.014317393,-0.00396023,0.046129517,0.047201484,-0.014032357,0.022413353,-0.045358356,0.032805618,-0.028126588,0.016215445,0.0038167643,0.00910542,0.021858174,-0.0077174916,0.011059745,0.010123504,-0.006234023,-0.03463821,-0.027045991,0.016282113,0.012717428,-0.0056470553,-0.06837906,0.016441835,-0.03017824,0.024803504,0.00036222,-0.03259219,-0.03856254,0.010987442,-0.06381896,-0.0073996074,-0.06145298,0.007142132,0.009130491,-0.056308318,0.031165022,0.016965965,0.022981772,0.0021278062,-0.012205885,0.062274743,-0.0113258,-0.011955865,-0.062540576,0.017033655,0.010259733,-0.0090154]', 'text-embedding-004', '2025-08-07T16:12:47.913467+00:00', '2025-08-08T12:23:23.826816+00:00', NULL, false, NULL, NULL, NULL, 'ai_extracted', 0.85, true, '90de4557-a9e1-40be-9d47-198745c4c57d', false, NULL, NULL, NULL),
-- ('51844d2a-dfdc-4c3c-88a7-065e6b547093', 'c21f8024-7553-4b6a-854b-ca5e50db2e0e', 'Robotic and rail-mounted hydrodemolition systems (Aqua Cutter 410V Evolution, Aqua Spine) for remote/confined-space work', 'differentiator', '[-0.020794837,-0.055438463,-0.086440824,0.015277306,0.0426645,-0.0059717665,0.04470523,-0.0031306176,0.010782912,0.0049896655,-0.009457796,0.026283178,-0.008992545,0.044584762,-0.0029311765,0.0017229525,0.051441923,0.028647462,-0.10225733,0.03206002,0.016595393,0.0024568096,0.06216971,-0.029414939,0.04044415,-0.055465225,0.019656269,-0.037306074,0.01849688,0.026021605,-0.035202216,-0.011250284,-0.056563757,-0.046492394,0.025447937,0.022419535,0.004611635,0.031958867,-0.036614183,0.067321785,-0.027569667,-0.023523789,0.015979355,0.047465157,0.015110762,0.057945687,-0.026956843,-0.01733476,-0.05050661,0.021373173,-0.009378576,0.061522152,-0.043960232,0.025131827,-0.0056578913,-0.0051135463,0.0074045616,-0.0070482963,0.0064242603,0.0013393974,0.05177465,-0.035620138,-0.041463535,0.021974651,0.00859552,-0.027734814,0.010377025,-0.034260582,-0.055277634,-0.01032649,-0.030524889,-0.008932568,0.013337852,0.000562748,-0.041680776,-0.03130831,0.0096361255,0.01301497,0.05607371,0.023138786,-0.011125433,0.03473743,0.051891215,0.095410205,0.020290429,-0.00044303853,0.10343576,-0.023387102,-0.038123533,-0.050335687,0.061542775,0.023361024,0.06841742,0.04029188,0.013450992,-0.01314863,-0.01769241,-0.0023030129,0.058840428,-0.034782283,-0.061649095,-0.031946786,-0.000304793,-0.016790729,0.013028241,0.065169215,-0.023238903,0.055003818,-0.0017722127,0.019589078,-0.059486955,0.036864486,-0.0035131332,0.005691874,0.0052134325,-0.015622468,-0.004450582,-0.025278766,-0.05290312,-0.05541552,0.06884509,-0.0011274577,0.044103377,0.045915484,0.06650117,0.03856914,0.014690176,0.018821763,-0.056864742,-0.0045039426,0.06389046,-0.08013729,-0.030780507,0.040273782,-0.04938719,-0.016909542,0.005476569,-0.025507137,-0.0047434852,0.04306229,0.00032447954,-0.028297758,-0.054067604,0.049065214,-0.006119436,-0.0022545392,0.04015598,0.0012672958,-0.07974725,0.040313035,0.036623925,-0.055361997,-0.07302932,-0.0067148996,-0.054210525,-0.076076835,0.024593743,-0.057076726,0.06564909,-0.01731232,0.039336964,0.038213097,0.039081153,0.02543544,-0.014559801,-0.012151203,-0.0033797005,-0.018664613,-0.003589409,-0.021054216,-0.020623341,-0.0064956727,-0.00183403,-0.046400692,-0.04175857,-0.019106444,-0.02550675,0.0334884,-0.0015968267,0.0053221257,-0.023327932,0.0052647153,0.05673605,-0.0062081898,0.00565498,-0.014443178,0.021576073,-0.015515704,-0.01691859,0.048852336,-0.013728006,-0.05902031,0.035780054,-0.02463394,-0.011961756,-0.03171834,0.022599176,0.03931062,0.03744101,-0.055931192,-0.0033512083,0.049742125,0.036054816,-0.037264522,0.0022090774,-0.022125548,-0.03367091,-0.04816241,0.0138660995,-0.0006026223,0.051332526,0.032842696,-0.10105597,-0.027187556,-0.015042927,-0.016614487,0.09355815,-0.023622587,0.04106618,-0.028270554,0.020093797,-0.003373312,0.102313004,0.04189193,0.03288058,0.036776595,-0.034340985,0.00052457803,0.037554525,-0.016932359,0.014128286,0.023734437,-0.00068035646,0.04618084,-0.0017872333,0.062239837,0.039485186,0.0023959952,-0.012823932,-0.007036042,-0.046871413,0.013471635,0.06360817,0.0011560012,0.018081844,-0.010671635,0.029179893,0.036171727,-0.05106897,-0.03728094,0.042455338,-0.015334873,0.040637184,0.03307628,-0.017785238,-0.053171556,0.019555401,0.008516602,-0.04890237,0.017490368,0.044981867,0.024997305,-0.037123524,-0.029735273,-0.057641447,0.0022028731,-0.03545839,0.03243888,0.011527621,-0.031708576,0.062264767,-0.005801271,-0.0653921,-0.021605836,-0.059058957,-0.015524876,-0.04045366,0.03641605,0.0037910477,-0.033869375,-0.037525415,-0.02245993,0.039694224,-0.01841306,0.0262372,-0.05098295,-0.003065337,0.01713908,0.0011560175,0.019187206,0.014245787,-0.027537996,-0.061057776,-0.07599582,0.050684024,-0.02273898,-0.009856321,0.013695423,-0.05265382,-0.006115864,0.030319504,0.023758803,-0.021526868,0.0056615393,0.0075112362,-0.035742294,-0.011214338,0.025009632,-0.027910406,-0.012803916,-0.018117439,0.03736733,0.020392735,0.0016441464,-0.02966964,0.00804438,-0.10351079,-0.014084316,-0.009866126,0.08600076,-0.049985543,-0.012464378,-0.020500002,0.028898718,0.007756124,-0.0012574636,0.008255213,-0.019157952,0.026180917,0.05477867,-0.024233485,0.017292015,-0.09816996,-0.0356785,0.008656646,0.03805199,-0.05617718,0.0039570658,0.03209629,-0.018496383,-0.013624648,0.009807884,0.025861237,-0.022331685,-0.017027628,-0.029628526,0.047115598,0.034720097,-0.01389521,-0.011343865,-0.0109058255,0.08517451,-0.025787521,-0.034135655,-0.036138013,-0.013062993,0.016709022,-0.021784792,0.05452557,0.03874397,-0.0002542121,-0.0090288455,0.01999386,-0.005983165,0.02044927,0.009167272,0.007884415,0.054252688,-0.05564557,-0.027122015,-0.03426073,0.021043045,0.020955907,-0.031131294,-0.0358326,0.022882465,-0.05474882,0.029823067,-0.019276934,0.0045514326,-0.033435646,-0.008322507,-0.0029706394,0.030542873,-0.029748315,0.102057084,-0.035966,-0.017578157,-0.036576625,0.016317187,0.014659869,0.03518747,0.040876422,-0.004398183,0.017974949,0.014924571,-0.006470508,0.08065653,0.019704062,-0.06451909,-0.05818285,-0.03913523,-0.010279245,0.030749446,-0.048458736,-0.06959318,-0.018058434,0.027055213,0.0061908304,0.027941724,0.013604766,0.057617243,0.022227136,0.012684993,-0.041694526,-0.032709863,0.013943969,-0.056873947,-0.012857218,0.024417235,0.016712232,0.01782168,0.07738441,-0.027645374,0.020728275,-0.039103907,-0.010983432,-0.039012305,0.036250036,0.0080328,-0.029942054,0.02156359,-0.005488711,0.04706146,0.0023583702,0.044748228,-0.0047139493,-0.027501713,0.057682645,0.019250786,0.00062078837,-0.07425989,-0.015180359,0.0064151664,-0.004180869,0.045920413,0.003995176,-0.009216205,0.009721614,-0.036689546,0.03266454,0.03475153,0.045378655,0.009807493,-0.09236378,-0.005187208,-0.012661199,0.042555556,-0.038952682,-0.05114247,-0.10386194,-0.00574164,-0.0062211803,0.072501294,0.03656655,-0.03074512,0.01833649,-0.012453132,-0.010146968,0.022543091,0.071187,0.034262586,-0.02428665,-0.037267268,-0.063312836,0.028104255,0.012115215,-0.05841488,-0.0014230274,0.0057817213,-0.0062226327,0.03247877,-0.00884588,0.029740766,0.00964997,0.03557751,-0.028413534,0.008766567,-0.021264754,-0.087809786,-0.042657472,0.024974767,-0.031268835,0.0014092508,-0.0592599,-0.02878959,0.060076185,-0.037836555,-0.0043006544,0.025113212,-0.0146853225,0.06931763,-0.029282192,-0.059653178,-0.019363359,-0.005379293,-0.030178478,-0.023423161,0.026291847,0.056373764,0.02505071,-0.049674205,0.035659395,-0.00861683,-0.019925185,0.05673091,0.014510244,0.038432423,-0.09335573,0.00845465,-0.016805872,-0.05114528,0.028861625,-0.025971228,0.025291163,-0.03825233,0.0061032586,0.0066358037,0.049867168,0.024485445,-0.01910676,0.0054223593,-0.00785252,0.011648212,-0.040175393,0.051943757,0.015662834,0.0027773234,-0.044052266,0.057360534,0.015180021,-0.021587344,-0.008379509,0.028687421,0.035911478,0.035641916,-0.017938418,0.02247,0.004737398,0.09297696,0.0053402698,0.039871033,0.03384111,0.028692914,0.0064860233,-0.0014581019,0.05102523,-0.006960604,-0.009962221,-0.00045268566,-0.050096504,-0.021176687,0.031708103,-0.057088327,-0.034706883,-0.00090971036,-0.03076141,0.012744919,-0.07166682,-0.03342863,-0.009492388,0.019026821,0.023311084,-0.004807367,-0.011904684,-0.04355968,-0.076879635,-0.0063492376,-0.008206928,-0.0083816275,0.010579773,-0.015130627,-0.0058256537,-0.00029311414,0.009065516,-0.025661368,-0.008368683,-0.011747688,-0.05499208,-0.008147796,-0.039382126,-0.038983792,0.040428247,-0.05619913,-0.0043626293,0.0061229444,-0.071562275,-0.0019232385,-0.005464464,-0.024770228,-0.0007956559,0.007990984,0.038971573,0.0226872,-0.028898863,-0.03576972,0.029075101,-0.07102194,0.06982652,-0.0012239537,0.008385525,0.028428659,0.008108056,-0.013468138,0.005534422,-0.016585883,-0.016330771,0.03511676,0.008797747,-0.0281796,0.020813068,-0.022267332,-0.043418884,-0.034633137,-0.06073448,-0.012886668,0.03542829,0.021191232,0.02639156,0.027856302,0.05762388,0.026680887,0.008051664,-0.04215603,-0.02113246,0.01391389,0.014324368,0.0034351181,-0.03824987,0.004648322,-0.0006281797,-0.014157819,0.030435583,-0.024549633,-0.0068470123,0.011620057,0.041678768,-0.012151031,-0.024414934,0.034481395,0.0025467984,0.03961277,-0.05840434,0.031756535,-0.09722573,-0.019387513,-0.04517191,0.0061454857,0.012119415,-0.0157175,0.052335024,-0.01662911,-0.004612367,-0.031400476,-0.027972937,-0.004110846,-0.032188088,-0.030873919,0.008992689,-0.019134104,0.044676762,-0.011306959,-0.063733466,0.029939398,-0.01674231,-0.027080817,0.011053339,0.024038311,-0.015547637,-0.0071286117,-0.0342187,-0.04828095,-0.07870935,-0.04197624,-2.5545609e-05,-0.003660038,-0.0042770696,-0.019982032,0.026537526,0.006676411,-0.040982433,-0.032556836,-0.04019285,0.07528407,-0.04842543,0.022099217,-0.050504733,-0.008293767,-0.000117507036,-0.023009451,-0.033486594,0.016271591,-0.07768736,-0.020823184,0.041548587,0.007479358,0.069570884,-0.003731337,0.0019727598,0.007690921,-0.032189123,0.04345419,0.039589766,-0.017895622,-0.015297495,0.057590093,0.0068486673,0.013381764,0.07823439,0.0023236843,0.010895707,0.0005825558,0.06436141,0.023444531,0.04877668,-0.033550482,0.018807547,-0.0023910874,-0.031064685,0.041971143,0.029147645,-0.03502309,-0.041155003,0.022185223,-0.008566826,0.033238996,-0.06699685,-0.04954697,-0.006829185,-0.016312746,0.03836151,0.05164884,-0.057906188,0.022148442,-0.061061446,-0.0090875365,0.012340346,-0.012319315,-0.021187253,-0.015130779,-0.079710916,0.091460735,-0.049225595,-0.00041292846,-0.022297038,-0.015176735,0.039370347,0.029154286,0.015451842,-0.012768226,-0.023894418,0.05586279,0.01012319,-0.0010528889,0.0007083263,-0.04565077,0.021423006,0.017953081]', 'text-embedding-004', '2025-08-07T20:16:43.645038+00:00', '2025-08-15T13:49:38.445726+00:00', NULL, false, NULL, NULL, NULL, 'ai_extracted', 0.9, true, '90de4557-a9e1-40be-9d47-198745c4c57d', false, NULL, NULL, NULL),
-- ('6b26a63c-c2e0-47d4-937a-7ea0ae520a48', '57313fec-3cbb-4ed1-965b-2f0319516f83', 'Tracy Arnold', 'key_personnel', NULL, NULL, '2025-08-07T18:33:27.07377+00:00', '2025-08-07T18:33:27.07377+00:00', NULL, false, NULL, NULL, NULL, 'manual', 1.0, false, NULL, false, NULL, NULL, NULL)
;

-- Sample data for tender_matches (11 total records)
-- INSERT INTO public.tender_matches VALUES
-- ('d6f9bb91-5c1f-4e80-88a3-60f6093fbf1f', 'c21f8024-7553-4b6a-854b-ca5e50db2e0e', '1d330c3f-d6c7-4266-9b03-7027f55e28b1', 0.65, 'new', '[]', 'GOOD MATCH: Clean sweep hydroblasting has strong qualifications for this tender. Limited capability match - may need partnering. Industry codes match well.', '2025-08-07T15:42:34.252793+00:00', '2025-08-07T13:42:34.779549+00:00', '2025-08-07T13:42:34.779549+00:00', NULL, NULL, NULL),
-- ('d78d58cb-4044-4d82-8226-0100e319b76d', 'c21f8024-7553-4b6a-854b-ca5e50db2e0e', 'cb15193f-35f5-42ed-996b-2b2bb72c64ae', 0.64, 'new', '[]', 'GOOD MATCH: Clean sweep hydroblasting has strong qualifications for this tender. Limited capability match - may need partnering. Industry codes match well.', '2025-08-07T15:42:35.378697+00:00', '2025-08-07T13:42:35.865133+00:00', '2025-08-07T13:42:35.865133+00:00', NULL, NULL, NULL),
-- ('f4397ea1-4a64-4204-8109-9cf9c11e779d', 'c21f8024-7553-4b6a-854b-ca5e50db2e0e', 'ebe85a68-8f24-49ea-a450-c912191de420', 0.63, 'new', '[]', 'GOOD MATCH: Clean sweep hydroblasting has strong qualifications for this tender. Limited capability match - may need partnering. Industry codes match well.', '2025-08-07T15:42:36.33424+00:00', '2025-08-07T13:42:36.835389+00:00', '2025-08-07T13:42:36.835389+00:00', NULL, NULL, NULL)
;

-- Sample data for naics_codes (2075 total records)
-- INSERT INTO public.naics_codes VALUES
-- ('11', 2022, 'Agriculture, Forestry, Fishing and Hunting', NULL, NULL, true, '2025-07-30T14:02:13.521436+00:00', '2025-07-30T14:02:13.521436+00:00', 2),
-- ('111', 2022, 'Crop Production', NULL, NULL, true, '2025-07-30T14:02:13.521436+00:00', '2025-07-30T14:02:13.521436+00:00', 3),
-- ('1111', 2022, 'Oilseed and Grain Farming', NULL, NULL, true, '2025-07-30T14:02:13.521436+00:00', '2025-07-30T14:02:13.521436+00:00', 4)
;

*/
