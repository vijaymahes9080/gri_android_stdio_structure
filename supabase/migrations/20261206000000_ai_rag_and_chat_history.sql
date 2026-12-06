-- =========================================================================
-- GRI MOBILE PORTAL — Cloud AI Knowledge Base (pgvector) & Multi-User Chat
-- Migration: 20261206000000_ai_rag_and_chat_history.sql
-- =========================================================================

-- 1. Enable pgvector for semantic similarity search
CREATE EXTENSION IF NOT EXISTS vector;

-- 2. Institutional Knowledge Base Documents (Public & Verified)
CREATE TABLE IF NOT EXISTS public.kb_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    category TEXT NOT NULL CHECK (category IN (
        'INSTITUTIONAL', 'ACADEMIC', 'STUDENT_SERVICES',
        'FACULTY_STAFF', 'RESEARCH', 'OFFICIAL_CIRCULARS', 'RURAL_ENGAGEMENT'
    )),
    source_url TEXT NOT NULL,
    language TEXT NOT NULL DEFAULT 'en',
    content_hash TEXT NOT NULL UNIQUE,
    version INTEGER NOT NULL DEFAULT 1,
    verified_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    is_outdated BOOLEAN NOT NULL DEFAULT false,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. Chunked Knowledge Records with 768-dim Embeddings (Gemini text-embedding-004)
CREATE TABLE IF NOT EXISTS public.kb_chunks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID NOT NULL REFERENCES public.kb_documents(id) ON DELETE CASCADE,
    chunk_index INTEGER NOT NULL,
    content TEXT NOT NULL,
    token_count INTEGER NOT NULL DEFAULT 0,
    embedding vector(768),
    fts tsvector GENERATED ALWAYS AS (to_tsvector('english', content)) STORED,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (document_id, chunk_index)
);

CREATE INDEX IF NOT EXISTS idx_kb_chunks_embedding
    ON public.kb_chunks USING ivfflat (embedding vector_cosine_ops) WITH (lists = 50);
CREATE INDEX IF NOT EXISTS idx_kb_chunks_fts ON public.kb_chunks USING gin (fts);

-- 4. Multi-User Chat Conversations
CREATE TABLE IF NOT EXISTS public.chat_conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL DEFAULT 'New Conversation',
    user_role_snapshot TEXT NOT NULL DEFAULT 'STUDENT',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_chat_conversations_user_updated
    ON public.chat_conversations(user_id, updated_at DESC);

-- 5. Multi-User Chat Messages
CREATE TABLE IF NOT EXISTS public.chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES public.chat_conversations(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    role TEXT NOT NULL CHECK (role IN ('user', 'assistant', 'system')),
    message TEXT NOT NULL,
    message_type TEXT NOT NULL DEFAULT 'text',
    language TEXT NOT NULL DEFAULT 'en',
    source_metadata JSONB NOT NULL DEFAULT '[]'::jsonb,
    confidence NUMERIC(4,3) NOT NULL DEFAULT 1.0,
    grounded BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_chat_messages_conv_created
    ON public.chat_messages(conversation_id, created_at ASC);

-- 6. Hybrid Semantic + Keyword Retrieval RPC
CREATE OR REPLACE FUNCTION public.match_kb_chunks(
    query_embedding vector(768),
    query_text TEXT DEFAULT '',
    match_count INTEGER DEFAULT 6,
    similarity_threshold FLOAT DEFAULT 0.45
)
RETURNS TABLE (
    chunk_id UUID,
    document_id UUID,
    title TEXT,
    category TEXT,
    source_url TEXT,
    is_outdated BOOLEAN,
    verified_at TIMESTAMPTZ,
    content TEXT,
    similarity FLOAT
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        c.id AS chunk_id,
        d.id AS document_id,
        d.title,
        d.category,
        d.source_url,
        d.is_outdated,
        d.verified_at,
        c.content,
        (1 - (c.embedding <=> query_embedding))::FLOAT AS similarity
    FROM public.kb_chunks c
    JOIN public.kb_documents d ON d.id = c.document_id
    WHERE c.embedding IS NOT NULL
      AND (1 - (c.embedding <=> query_embedding)) >= similarity_threshold
    ORDER BY c.embedding <=> query_embedding
    LIMIT match_count;
$$;

-- 7. Fail-Closed Row-Level Security (RLS)
ALTER TABLE public.kb_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kb_chunks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

-- Public/authenticated read for verified knowledge base; admin-only write
DROP POLICY IF EXISTS "Public read verified kb_documents" ON public.kb_documents;
CREATE POLICY "Public read verified kb_documents" ON public.kb_documents
    FOR SELECT USING (true);

DROP POLICY IF EXISTS "Admin manage kb_documents" ON public.kb_documents;
CREATE POLICY "Admin manage kb_documents" ON public.kb_documents
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.user_profiles up
            WHERE up.auth_user_id = auth.uid()
              AND up.active_role IN ('ADMIN', 'SUPER_ADMIN')
              AND up.status = 'APPROVED'
        )
    );

DROP POLICY IF EXISTS "Public read kb_chunks" ON public.kb_chunks;
CREATE POLICY "Public read kb_chunks" ON public.kb_chunks
    FOR SELECT USING (true);

DROP POLICY IF EXISTS "Admin manage kb_chunks" ON public.kb_chunks;
CREATE POLICY "Admin manage kb_chunks" ON public.kb_chunks
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.user_profiles up
            WHERE up.auth_user_id = auth.uid()
              AND up.active_role IN ('ADMIN', 'SUPER_ADMIN')
              AND up.status = 'APPROVED'
        )
    );

-- Strict per-user isolation on chat_conversations
DROP POLICY IF EXISTS "Users manage own conversations" ON public.chat_conversations;
CREATE POLICY "Users manage own conversations" ON public.chat_conversations
    FOR ALL
    USING (auth.uid() IS NOT NULL AND auth.uid() = user_id)
    WITH CHECK (auth.uid() IS NOT NULL AND auth.uid() = user_id);

-- Strict per-user isolation on chat_messages (must also own parent conversation)
DROP POLICY IF EXISTS "Users manage own messages" ON public.chat_messages;
CREATE POLICY "Users manage own messages" ON public.chat_messages
    FOR ALL
    USING (
        auth.uid() IS NOT NULL
        AND auth.uid() = user_id
        AND EXISTS (
            SELECT 1 FROM public.chat_conversations cc
            WHERE cc.id = conversation_id AND cc.user_id = auth.uid()
        )
    )
    WITH CHECK (
        auth.uid() IS NOT NULL
        AND auth.uid() = user_id
        AND EXISTS (
            SELECT 1 FROM public.chat_conversations cc
            WHERE cc.id = conversation_id AND cc.user_id = auth.uid()
        )
    );

