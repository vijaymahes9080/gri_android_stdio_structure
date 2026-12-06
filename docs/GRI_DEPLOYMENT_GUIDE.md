# GRI AI Chatbot Deployment Guide

1. **Apply Database Migration:**
   ```bash
   supabase db push
   ```
   Applies `supabase/migrations/20261206000000_ai_rag_and_chat_history.sql` (`pgvector`, `kb_documents`, `kb_chunks`, `chat_conversations`, `chat_messages`, RLS).
2. **Set Edge Function Secrets:**
   ```bash
   supabase secrets set GEMINI_API_KEY=<your-gemini-key>
   ```
3. **Deploy Edge Functions:**
   ```bash
   supabase functions deploy sahayak-chat
   supabase functions deploy kb-ingest
   ```
4. **Ingest Knowledge Base:**
   ```bash
   python scripts/ingest_gri_knowledge_base.py
   ```
5. **Run / Build Flutter App with Cloud Credentials:**
   ```bash
   flutter run --dart-define=SUPABASE_URL=https://<ref>.supabase.co --dart-define=SUPABASE_ANON_KEY=<anon-key>
   ```

