-- =====================================================
-- Supabase Agents Knowledge Base Setup
-- Creates vector storage for specialized SQL and Functions agents
-- =====================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pg_trgm;    -- For text search
CREATE EXTENSION IF NOT EXISTS btree_gin;  -- For better indexing

-- =====================================================
-- KNOWLEDGE BASE TABLES
-- =====================================================

-- SQL Knowledge Base (PostgreSQL, Supabase SQL docs, examples)
CREATE TABLE sql_knowledge_embeddings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  content text NOT NULL,
  embedding vector(768), -- Gemini embedding dimension
  metadata jsonb DEFAULT '{}'::jsonb,
  document_type text DEFAULT 'sql_doc',
  section text,
  tags text[] DEFAULT '{}',
  source_url text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Edge Functions Knowledge Base (Deno, TypeScript, deployment docs)
CREATE TABLE functions_knowledge_embeddings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  content text NOT NULL,
  embedding vector(768), -- Gemini embedding dimension
  metadata jsonb DEFAULT '{}'::jsonb,
  document_type text DEFAULT 'functions_doc', 
  section text,
  tags text[] DEFAULT '{}',
  source_url text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- =====================================================
-- AGENT INTERACTION TRACKING
-- =====================================================

-- Agent conversations history
CREATE TABLE agent_conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_type text NOT NULL CHECK (agent_type IN ('sql_specialist', 'functions_specialist')),
  user_query text NOT NULL,
  agent_response text NOT NULL,
  context_used jsonb DEFAULT '[]'::jsonb, -- References to knowledge chunks used
  feedback_score integer CHECK (feedback_score BETWEEN 1 AND 5),
  feedback_comment text,
  session_id text,
  response_time_ms integer,
  tokens_used integer,
  created_at timestamptz DEFAULT now()
);

-- Code generations tracking
CREATE TABLE code_generations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id uuid REFERENCES agent_conversations(id) ON DELETE CASCADE,
  agent_type text NOT NULL,
  task_description text NOT NULL,
  generated_code text NOT NULL,
  language text NOT NULL, -- 'sql', 'typescript', 'javascript', etc.
  was_executed boolean DEFAULT false,
  execution_result jsonb,
  quality_score integer CHECK (quality_score BETWEEN 1 AND 5),
  created_at timestamptz DEFAULT now()
);

-- Agent feedback and improvement tracking  
CREATE TABLE agent_feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id uuid REFERENCES agent_conversations(id) ON DELETE CASCADE,
  feedback_type text NOT NULL CHECK (feedback_type IN ('positive', 'negative', 'suggestion')),
  feedback_text text NOT NULL,
  improvement_area text, -- 'accuracy', 'completeness', 'style', 'performance'
  user_email text,
  created_at timestamptz DEFAULT now()
);

-- =====================================================
-- VECTOR SEARCH INDEXES
-- =====================================================

-- HNSW indexes for fast vector similarity search
CREATE INDEX sql_knowledge_embeddings_vector_idx 
  ON sql_knowledge_embeddings 
  USING hnsw (embedding vector_cosine_ops)
  WITH (m = 16, ef_construction = 64);

CREATE INDEX functions_knowledge_embeddings_vector_idx 
  ON functions_knowledge_embeddings 
  USING hnsw (embedding vector_cosine_ops)
  WITH (m = 16, ef_construction = 64);

-- Additional indexes for filtering and performance
CREATE INDEX sql_knowledge_embeddings_tags_idx ON sql_knowledge_embeddings USING gin(tags);
CREATE INDEX sql_knowledge_embeddings_section_idx ON sql_knowledge_embeddings(section);
CREATE INDEX sql_knowledge_embeddings_document_type_idx ON sql_knowledge_embeddings(document_type);

CREATE INDEX functions_knowledge_embeddings_tags_idx ON functions_knowledge_embeddings USING gin(tags);
CREATE INDEX functions_knowledge_embeddings_section_idx ON functions_knowledge_embeddings(section);
CREATE INDEX functions_knowledge_embeddings_document_type_idx ON functions_knowledge_embeddings(document_type);

-- Text search indexes for hybrid search
CREATE INDEX sql_knowledge_content_text_idx ON sql_knowledge_embeddings USING gin(to_tsvector('english', content));
CREATE INDEX functions_knowledge_content_text_idx ON functions_knowledge_embeddings USING gin(to_tsvector('english', content));

-- Conversation indexes
CREATE INDEX agent_conversations_agent_type_idx ON agent_conversations(agent_type);
CREATE INDEX agent_conversations_created_at_idx ON agent_conversations(created_at DESC);
CREATE INDEX agent_conversations_session_id_idx ON agent_conversations(session_id);

-- =====================================================
-- SEARCH FUNCTIONS
-- =====================================================

-- Vector similarity search for SQL knowledge
CREATE OR REPLACE FUNCTION search_sql_knowledge(
  query_embedding vector(768),
  match_threshold float DEFAULT 0.3,
  match_count int DEFAULT 5,
  filter_tags text[] DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  content text,
  metadata jsonb,
  section text,
  tags text[],
  source_url text,
  similarity float
)
LANGUAGE sql
STABLE
AS $$
  SELECT
    ske.id,
    ske.content,
    ske.metadata,
    ske.section,
    ske.tags,
    ske.source_url,
    1 - (ske.embedding <=> query_embedding) AS similarity
  FROM sql_knowledge_embeddings ske
  WHERE 
    1 - (ske.embedding <=> query_embedding) > match_threshold
    AND (filter_tags IS NULL OR ske.tags && filter_tags)
  ORDER BY ske.embedding <=> query_embedding
  LIMIT match_count;
$$;

-- Vector similarity search for Functions knowledge
CREATE OR REPLACE FUNCTION search_functions_knowledge(
  query_embedding vector(768),
  match_threshold float DEFAULT 0.3,
  match_count int DEFAULT 5,
  filter_tags text[] DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  content text,
  metadata jsonb,
  section text,
  tags text[],
  source_url text,
  similarity float
)
LANGUAGE sql
STABLE
AS $$
  SELECT
    fke.id,
    fke.content,
    fke.metadata,
    fke.section,
    fke.tags,
    fke.source_url,
    1 - (fke.embedding <=> query_embedding) AS similarity
  FROM functions_knowledge_embeddings fke
  WHERE 
    1 - (fke.embedding <=> query_embedding) > match_threshold
    AND (filter_tags IS NULL OR fke.tags && filter_tags)
  ORDER BY fke.embedding <=> query_embedding
  LIMIT match_count;
$$;

-- Hybrid search combining vector and text search
CREATE OR REPLACE FUNCTION hybrid_search_sql(
  query_text text,
  query_embedding vector(768),
  match_threshold float DEFAULT 0.3,
  match_count int DEFAULT 5
)
RETURNS TABLE (
  id uuid,
  content text,
  metadata jsonb,
  section text,
  similarity float,
  text_rank float,
  combined_score float
)
LANGUAGE sql
STABLE
AS $$
  WITH vector_search AS (
    SELECT 
      id,
      content,
      metadata,
      section,
      1 - (embedding <=> query_embedding) AS similarity
    FROM sql_knowledge_embeddings
    WHERE 1 - (embedding <=> query_embedding) > match_threshold
  ),
  text_search AS (
    SELECT 
      id,
      ts_rank(to_tsvector('english', content), plainto_tsquery('english', query_text)) AS text_rank
    FROM sql_knowledge_embeddings
    WHERE to_tsvector('english', content) @@ plainto_tsquery('english', query_text)
  )
  SELECT 
    vs.id,
    vs.content,
    vs.metadata,
    vs.section,
    vs.similarity,
    COALESCE(ts.text_rank, 0) AS text_rank,
    (vs.similarity * 0.7 + COALESCE(ts.text_rank, 0) * 0.3) AS combined_score
  FROM vector_search vs
  LEFT JOIN text_search ts ON vs.id = ts.id
  ORDER BY combined_score DESC
  LIMIT match_count;
$$;

-- Similar hybrid search for functions
CREATE OR REPLACE FUNCTION hybrid_search_functions(
  query_text text,
  query_embedding vector(768),
  match_threshold float DEFAULT 0.3,
  match_count int DEFAULT 5
)
RETURNS TABLE (
  id uuid,
  content text,
  metadata jsonb,
  section text,
  similarity float,
  text_rank float,
  combined_score float
)
LANGUAGE sql
STABLE
AS $$
  WITH vector_search AS (
    SELECT 
      id,
      content,
      metadata,
      section,
      1 - (embedding <=> query_embedding) AS similarity
    FROM functions_knowledge_embeddings
    WHERE 1 - (embedding <=> query_embedding) > match_threshold
  ),
  text_search AS (
    SELECT 
      id,
      ts_rank(to_tsvector('english', content), plainto_tsquery('english', query_text)) AS text_rank
    FROM functions_knowledge_embeddings
    WHERE to_tsvector('english', content) @@ plainto_tsquery('english', query_text)
  )
  SELECT 
    vs.id,
    vs.content,
    vs.metadata,
    vs.section,
    vs.similarity,
    COALESCE(ts.text_rank, 0) AS text_rank,
    (vs.similarity * 0.7 + COALESCE(ts.text_rank, 0) * 0.3) AS combined_score
  FROM vector_search vs
  LEFT JOIN text_search ts ON vs.id = ts.id
  ORDER BY combined_score DESC
  LIMIT match_count;
$$;

-- =====================================================
-- UTILITY FUNCTIONS
-- =====================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Add triggers for automatic updated_at
CREATE TRIGGER update_sql_knowledge_embeddings_updated_at BEFORE UPDATE ON sql_knowledge_embeddings FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();
CREATE TRIGGER update_functions_knowledge_embeddings_updated_at BEFORE UPDATE ON functions_knowledge_embeddings FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

-- =====================================================
-- ROW LEVEL SECURITY (Optional - can be enabled later)
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE sql_knowledge_embeddings ENABLE ROW LEVEL SECURITY;
ALTER TABLE functions_knowledge_embeddings ENABLE ROW LEVEL SECURITY;
ALTER TABLE agent_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE code_generations ENABLE ROW LEVEL SECURITY;
ALTER TABLE agent_feedback ENABLE ROW LEVEL SECURITY;

-- Create policies for public read access (adjust as needed)
CREATE POLICY "Allow public read access on sql_knowledge_embeddings" 
  ON sql_knowledge_embeddings FOR SELECT 
  USING (true);

CREATE POLICY "Allow public read access on functions_knowledge_embeddings" 
  ON functions_knowledge_embeddings FOR SELECT 
  USING (true);

-- Allow service role full access
CREATE POLICY "Allow service role full access on sql_knowledge_embeddings" 
  ON sql_knowledge_embeddings FOR ALL 
  TO service_role
  USING (true);

CREATE POLICY "Allow service role full access on functions_knowledge_embeddings" 
  ON functions_knowledge_embeddings FOR ALL 
  TO service_role
  USING (true);

CREATE POLICY "Allow service role full access on agent_conversations" 
  ON agent_conversations FOR ALL 
  TO service_role
  USING (true);

CREATE POLICY "Allow service role full access on code_generations" 
  ON code_generations FOR ALL 
  TO service_role
  USING (true);

CREATE POLICY "Allow service role full access on agent_feedback" 
  ON agent_feedback FOR ALL 
  TO service_role
  USING (true);

-- =====================================================
-- SAMPLE DATA (Optional)
-- =====================================================

-- Insert some sample SQL knowledge
INSERT INTO sql_knowledge_embeddings (content, section, tags, metadata) VALUES
(
  'CREATE TABLE example (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL);',
  'DDL Examples',
  ARRAY['create-table', 'uuid', 'primary-key'],
  '{"difficulty": "beginner", "category": "table-creation"}'::jsonb
),
(
  'SELECT * FROM table1 t1 JOIN table2 t2 ON t1.id = t2.table1_id WHERE t1.created_at > NOW() - INTERVAL ''1 day'';',
  'Query Examples', 
  ARRAY['select', 'join', 'date-filter'],
  '{"difficulty": "intermediate", "category": "joins"}'::jsonb
);

-- Insert some sample Functions knowledge
INSERT INTO functions_knowledge_embeddings (content, section, tags, metadata) VALUES
(
  'import { serve } from "https://deno.land/std@0.168.0/http/server.ts"; serve(async (req) => { return new Response("Hello World"); });',
  'Basic Setup',
  ARRAY['deno', 'serve', 'http'],
  '{"difficulty": "beginner", "category": "setup"}'::jsonb
),
(
  'const corsHeaders = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };',
  'CORS Configuration',
  ARRAY['cors', 'headers', 'api'],
  '{"difficulty": "intermediate", "category": "configuration"}'::jsonb
);

-- =====================================================
-- COMPLETION MESSAGE
-- =====================================================

-- Log successful migration
DO $$
BEGIN
  RAISE NOTICE 'Supabase Agents Knowledge Base setup completed successfully!';
  RAISE NOTICE 'Created tables: sql_knowledge_embeddings, functions_knowledge_embeddings, agent_conversations, code_generations, agent_feedback';
  RAISE NOTICE 'Created search functions: search_sql_knowledge, search_functions_knowledge, hybrid_search_sql, hybrid_search_functions';
  RAISE NOTICE 'Ready for specialized agent deployment!';
END $$;