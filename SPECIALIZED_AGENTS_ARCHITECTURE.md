# Specialized Development Agents Architecture
**Supabase Edge Functions Implementation**

## 🏗️ Celotna Arhitektura

```
┌─────────────────────────────────────────────────────────────┐
│                    Claude Code Interface                    │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                Supabase Edge Functions                      │
│                                                             │
│  ┌─────────────────────┐    ┌─────────────────────────────┐ │
│  │   SQL Specialist    │    │ Edge Functions Specialist   │ │
│  │     Agent           │    │        Agent                │ │
│  │                     │    │                             │ │
│  │ • PostgreSQL        │    │ • Deno/TypeScript           │ │
│  │ • pgvector          │    │ • Edge Function patterns    │ │
│  │ • RLS policies      │    │ • API integrations          │ │
│  │ • Migrations        │    │ • Performance optimization  │ │
│  └─────────────────────┘    └─────────────────────────────┘ │
│              │                            │                 │
│              ▼                            ▼                 │
│  ┌─────────────────────┐    ┌─────────────────────────────┐ │
│  │  SQL Knowledge Base │    │ Functions Knowledge Base    │ │
│  │    (pgvector)       │    │      (pgvector)             │ │
│  └─────────────────────┘    └─────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│              Supabase Database                              │
│                                                             │
│  • sql_knowledge_embeddings                                 │
│  • functions_knowledge_embeddings                           │
│  • agent_conversations                                      │
│  • code_generations                                         │
└─────────────────────────────────────────────────────────────┘
```

## 📁 Datotečna Struktura

```
tender-scraper/
├── supabase/
│   ├── functions/
│   │   ├── sql-agent/
│   │   │   ├── index.ts              # SQL Specialist Agent
│   │   │   └── prompts/
│   │   │       └── sql-expert.md     # SQL expert system prompt
│   │   │
│   │   ├── functions-agent/
│   │   │   ├── index.ts              # Edge Functions Specialist
│   │   │   └── prompts/
│   │   │       └── functions-expert.md # Functions expert prompt
│   │   │
│   │   ├── shared/
│   │   │   ├── rag-pipeline.ts       # Skupna RAG logika
│   │   │   ├── vector-search.ts      # pgvector search utilities
│   │   │   └── llm-client.ts         # LLM API calls
│   │   │
│   │   └── import_map.json           # Dependency management
│   │
│   └── migrations/
│       ├── create_knowledge_tables.sql
│       └── setup_agent_schema.sql
└── knowledge-bases/
    ├── sql-docs/                     # SQL dokumentacija
    └── functions-docs/               # Edge Functions dokumentacija
```

## 🎯 Kako Deluje

### **1. User Request Flow**
```typescript
// Claude Code interface
User: "Kreira mi optimiziran query za tender matching"

// Routing logic
Request → Intent Detection → SQL Agent

// SQL Agent response
Generate: PostgreSQL query z pgvector similarity search
```

### **2. Agent Specialization**

#### **SQL Specialist Agent**
```typescript
// Endpoint: /functions/v1/sql-agent
{
  "specialization": "PostgreSQL & Supabase SQL",
  "capabilities": [
    "Complex JOIN queries",
    "pgvector similarity searches", 
    "RLS policy creation",
    "Performance optimization",
    "Schema migrations",
    "Index recommendations"
  ],
  "knowledge_base": "sql_knowledge_embeddings",
  "output_format": "SQL code + explanations"
}
```

#### **Edge Functions Specialist Agent**
```typescript
// Endpoint: /functions/v1/functions-agent  
{
  "specialization": "Deno TypeScript & Edge Functions",
  "capabilities": [
    "Edge Function implementation",
    "CORS & authentication setup",
    "API integrations (OpenAI, Gemini)",
    "Error handling patterns",
    "Performance within 256MB limits",
    "Deployment configurations"
  ],
  "knowledge_base": "functions_knowledge_embeddings", 
  "output_format": "TypeScript code + deployment instructions"
}
```

## 🔄 Implementacija Workflow

### **Phase 1: Knowledge Base Setup**
```sql
-- Kreira tabele za embeddings
CREATE TABLE sql_knowledge_embeddings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  content text NOT NULL,
  embedding vector(1536),
  metadata jsonb,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE functions_knowledge_embeddings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), 
  content text NOT NULL,
  embedding vector(1536),
  metadata jsonb,
  created_at timestamptz DEFAULT now()
);
```

### **Phase 2: Agent Implementation**
```typescript
// sql-agent/index.ts
import { serve } from "https://deno.land/std/http/server.ts";
import { createSupabaseClient } from "../shared/supabase-client.ts";
import { performVectorSearch } from "../shared/vector-search.ts";
import { generateResponse } from "../shared/llm-client.ts";

serve(async (req) => {
  const { task, context } = await req.json();
  
  // 1. Search SQL knowledge base
  const relevantDocs = await performVectorSearch(
    task, 
    "sql_knowledge_embeddings",
    { limit: 5 }
  );
  
  // 2. Generate SQL code
  const sqlCode = await generateResponse({
    prompt: SQL_EXPERT_PROMPT,
    context: relevantDocs,
    task: task,
    model: "claude-3.5-sonnet"
  });
  
  return new Response(JSON.stringify({ 
    sql: sqlCode,
    explanation: "...",
    source: "sql-specialist"
  }));
});
```

### **Phase 3: Claude Code Integration**
```bash
# Deployment
supabase functions deploy sql-agent
supabase functions deploy functions-agent

# Usage via API
curl -X POST https://your-project.supabase.co/functions/v1/sql-agent \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY" \
  -d '{
    "task": "Kreira query za iskanje podobnih tenders",
    "context": "Uporabljam pgvector za similarity search"
  }'
```

## 🎨 User Experience

### **Primer 1: SQL Development**
```
User: "Rabiš optimiziran query za matching tenders"

SQL Agent Response:
```sql
-- Optimized tender matching query
WITH similarity_search AS (
  SELECT 
    t.id,
    t.title,
    t.description,
    1 - (t.embedding <=> $1::vector) AS similarity_score
  FROM tenders t
  WHERE t.active = true
  ORDER BY t.embedding <=> $1::vector
  LIMIT 10
)
SELECT * FROM similarity_search 
WHERE similarity_score > 0.7;
```
Explanation: Uses cosine distance for fast similarity search...
```

### **Primer 2: Edge Function Development**
```
User: "Implementiraj Edge Function za generating embeddings"

Functions Agent Response:
```typescript
// embeddings-generator/index.ts
import { serve } from "https://deno.land/std/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

serve(async (req) => {
  try {
    const { texts } = await req.json();
    
    // Generate embeddings using OpenAI
    const embeddings = await generateEmbeddings(texts);
    
    // Store in database
    const { data, error } = await supabase
      .from('embeddings')
      .insert(embeddings);
      
    return new Response(JSON.stringify({ success: true, data }));
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), 
      { status: 500 });
  }
});
```
Deployment: `supabase functions deploy embeddings-generator`
```

## 🚀 Prednosti

### **Specialized Expertise**
- **SQL Agent**: Pozna vse PostgreSQL/Supabase specifike
- **Functions Agent**: Razume Deno runtime omejitve in best practices

### **Always Available**
- Hosted v Supabase Edge Functions
- Dostopen kjerkoli via API
- Ni potrebe po local setup

### **Scalable & Cost-Effective** 
- Pay-per-use model
- Automatic scaling
- Shared knowledge bases

### **Integration Ready**
- RESTful API interface
- JSON input/output
- Easy Claude Code integration

## 🔧 Deployment Commands

```bash
# Setup
supabase init
supabase link --project-ref your-project

# Deploy agents
supabase functions deploy sql-agent
supabase functions deploy functions-agent

# Test
curl -X POST https://your-project.supabase.co/functions/v1/sql-agent \
  -d '{"task": "create tender matching query"}'
```

## 📈 Monitoring & Maintenance

- **Logs**: Supabase Dashboard → Functions → Logs
- **Performance**: Memory/CPU usage tracking
- **Feedback**: User ratings za generated code quality
- **Updates**: Knowledge base refresh via automated pipeline

---

**Result**: Dva specializirana development agenta, vedno dostopna iz oblaka, ki generirata visokokakovostno SQL in TypeScript kodo glede na tvoje specifične potrebe.