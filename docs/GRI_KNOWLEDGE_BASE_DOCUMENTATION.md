# GRI Institutional Knowledge Base Documentation

- **Primary Sources:** Official GRI portal (`https://ruraluniv.ac.in/`) and verified canonical datasets in `data/official/canonical/` (`schools.json`, `programmes.json`, `faculty.json`, `notices.json`, `facilities.json`, `leadership.json`, `units.json`).
- **Ingestion Pipeline (`scripts/ingest_gri_knowledge_base.py` & `supabase/functions/kb-ingest/index.ts`):**
  - Normalizes records, chunks text (~900 chars), computes SHA-256 `content_hash` for deduplication, and stores `source_url`, `category`, `version`, `verified_at`, and `is_outdated`.
  - Admin-only `kb-ingest` Edge Function enforces `ADMIN`/`SUPER_ADMIN` JWT verification before upserting `kb_documents` and `kb_chunks`.

