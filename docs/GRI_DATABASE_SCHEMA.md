# GRI AI & Multi-User Chat Database Schema

Defined in `supabase/migrations/20261206000000_ai_rag_and_chat_history.sql`:
- **`kb_documents`**: `id (UUID PK)`, `title`, `category`, `source_url`, `language`, `content_hash (UNIQUE)`, `version`, `verified_at`, `is_outdated`, `metadata (JSONB)`.
- **`kb_chunks`**: `id (UUID PK)`, `document_id (FK)`, `chunk_index`, `content`, `token_count`, `embedding (vector(768))`, `fts (tsvector)`.
- **`chat_conversations`**: `id (UUID PK)`, `user_id (FK auth.users)`, `title`, `user_role_snapshot`, `created_at`, `updated_at`.
- **`chat_messages`**: `id (UUID PK)`, `conversation_id (FK)`, `user_id (FK auth.users)`, `role`, `message`, `message_type`, `language`, `source_metadata (JSONB)`, `confidence`, `grounded`, `created_at`.
- **RPC:** `match_kb_chunks(query_embedding, query_text, match_count, similarity_threshold)`.

