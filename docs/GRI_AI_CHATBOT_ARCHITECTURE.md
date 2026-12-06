# GRI-Sahayak AI Chatbot Architecture

1. **Client Layer (`AskGriAiScreen`, `GriProvider`):**
   - Multi-conversation drawer (New Chat, Search, Switch, Delete), Language selector (`Auto`, `EN`, `TA`), typing state, and offline-first persistence (`LocalDataStoreService`).
2. **Authenticated Cloud Orchestration (`supabase/functions/sahayak-chat/index.ts`):**
   - Verifies Supabase JWT (`auth.getUser()`), resolves `active_role` and `status` from `user_profiles`, and refuses prompt-injection attempts.
   - Generates 768-dim query embeddings (`text-embedding-004`) and calls `match_kb_chunks` (`pgvector` cosine similarity).
   - Queries role-gated personal records (`student_courses`) only for verified `STUDENT`/`SCHOLAR` sessions.
   - Wraps retrieved chunks in `<untrusted_context>` and synthesizes grounded English/Tamil replies via `gemini-2.5-flash`.
3. **Offline Fallback (`SahayakKnowledgeEngine` + `OfficialRagService`):**
   - When `--dart-define` Supabase/LLM credentials are absent or offline, executes deterministic bilingual retrieval with follow-up context and role-gated personal checks.

