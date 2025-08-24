-- Enable pgvector extension if not already enabled
CREATE EXTENSION IF NOT EXISTS vector;

-- Supabase SQL Knowledge Base
CREATE TABLE IF NOT EXISTS sql_knowledge_embeddings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  content text NOT NULL,
  embedding vector(1536), -- OpenAI embedding dimension
  metadata jsonb DEFAULT '{}',
  document_type text DEFAULT 'sql_doc',
  section text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Edge Functions Knowledge Base  
CREATE TABLE IF NOT EXISTS functions_knowledge_embeddings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  content text NOT NULL,
  embedding vector(1536), -- OpenAI embedding dimension
  metadata jsonb DEFAULT '{}',
  document_type text DEFAULT 'functions_doc', 
  section text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Agent conversations history
CREATE TABLE IF NOT EXISTS agent_conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_type text NOT NULL, -- 'sql' or 'functions'
  user_query text NOT NULL,
  agent_response text NOT NULL,
  context_used jsonb DEFAULT '[]',
  feedback_score integer, -- 1-5 rating
  feedback_comment text,
  session_id text,
  created_at timestamptz DEFAULT now()
);

-- Code generations tracking
CREATE TABLE IF NOT EXISTS code_generations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_type text NOT NULL,
  task_description text NOT NULL,
  generated_code text NOT NULL,
  language text NOT NULL, -- 'sql', 'typescript', etc.
  was_used boolean DEFAULT false,
  quality_score integer, -- 1-5 rating
  conversation_id uuid REFERENCES agent_conversations(id),
  created_at timestamptz DEFAULT now()
);

-- Create indexes for vector similarity search
CREATE INDEX IF NOT EXISTS sql_knowledge_embeddings_vector_idx 
  ON sql_knowledge_embeddings 
  USING hnsw (embedding vector_cosine_ops);

CREATE INDEX IF NOT EXISTS functions_knowledge_embeddings_vector_idx 
  ON functions_knowledge_embeddings 
  USING hnsw (embedding vector_cosine_ops);

-- Create search functions for vector similarity
CREATE OR REPLACE FUNCTION search_sql_knowledge(
  query_embedding vector(1536),
  match_threshold float DEFAULT 0.3,
  match_count int DEFAULT 5
)
RETURNS TABLE (
  id uuid,
  content text,
  metadata jsonb,
  section text,
  similarity float
)
LANGUAGE sql
STABLE
AS $$
  SELECT
    id,
    content,
    metadata,
    section,
    1 - (sql_knowledge_embeddings.embedding <=> query_embedding) AS similarity
  FROM sql_knowledge_embeddings
  WHERE 1 - (sql_knowledge_embeddings.embedding <=> query_embedding) > match_threshold
  ORDER BY sql_knowledge_embeddings.embedding <=> query_embedding
  LIMIT match_count;
$$;

CREATE OR REPLACE FUNCTION search_functions_knowledge(
  query_embedding vector(1536),
  match_threshold float DEFAULT 0.3,
  match_count int DEFAULT 5
)
RETURNS TABLE (
  id uuid,
  content text,
  metadata jsonb,
  section text,
  similarity float
)
LANGUAGE sql
STABLE
AS $$
  SELECT
    id,
    content,
    metadata,
    section,
    1 - (functions_knowledge_embeddings.embedding <=> query_embedding) AS similarity
  FROM functions_knowledge_embeddings
  WHERE 1 - (functions_knowledge_embeddings.embedding <=> query_embedding) > match_threshold
  ORDER BY functions_knowledge_embeddings.embedding <=> query_embedding
  LIMIT match_count;
$$;

-- Row Level Security (optional - can be enabled later)
-- ALTER TABLE sql_knowledge_embeddings ENABLE ROW LEVEL SECURITY;
-- ALTER TABLE functions_knowledge_embeddings ENABLE ROW LEVEL SECURITY;
-- ALTER TABLE agent_conversations ENABLE ROW LEVEL SECURITY;
-- ALTER TABLE code_generations ENABLE ROW LEVEL SECURITY;