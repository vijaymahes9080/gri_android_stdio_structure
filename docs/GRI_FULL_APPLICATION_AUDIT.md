# GRI Official Mobile Application — Full Application Audit

**Project:** The Gandhigram Rural Institute (Deemed to be University) Official Mobile Portal (`gri_app`)  
**Audit Date:** December 2026  
**Scope:** Complete Flutter codebase (`lib/`), Supabase backend (`supabase/`), bundled canonical datasets (`data/official/canonical/`), and test suite (`test/`).

---

## 1. Existing Architecture
- **Framework:** Flutter 3.x / Dart `^3.5.0` (Material 3, Impeller rendering engine).
- **Presentation Layer (`lib/screens/`, `lib/widgets/`):** 46 screens and 8 shared widgets styled via `GriColors`, `GriTypography`, `GriMetrics`, and `GriMotion`.
- **State Orchestration (`lib/providers/gri_provider.dart`):** Single `ChangeNotifier` (`GriProvider`) managing active user profile, 10 `UserRole` values, `AccountStatus` gating, `NavigationTab` routing, theme, text scaling, and modal overlays.
- **Services Layer (`lib/services/`):** 13 services (`SeedDataService`, `LocalDataStoreService`, `SupabaseService`, `OfficialCatalogService`, `OfficialWebSyncService`, `SahayakKnowledgeEngine`, `OfficialRagService`, `DocumentCertificationService`, `NotificationService`, `TelegramBotService`, `ActivityLoggingService`, `VerifiedInstitution`).
- **Persistence:** Offline-first `SharedPreferences` vault (`LocalDataStoreService`) paired with optional Supabase PostgreSQL 16 mirroring (`SupabaseService` via `--dart-define=SUPABASE_URL` / `SUPABASE_ANON_KEY`).

## 2. Current Chatbot Architecture
- **UI (`lib/screens/ask_gri_ai_screen.dart`):** Single-screen chat interface with 6 suggested prompts, message list, and a "Clear History" button.
- **Engine (`lib/services/sahayak_knowledge_engine.dart` & `official_rag_service.dart`):**
  - `SahayakKnowledgeEngine` relies on 12 static `_KnowledgeEntry` keyword rules.
  - `OfficialRagService` performs deterministic token-matching over `OfficialCatalogService` (bundled JSONs).
  - **Limitations:** No `pgvector` semantic search, no cloud LLM orchestration, no conversation-context memory for follow-ups, limited Tamil synthesis, and no multi-conversation history UI.

## 3. Backend & Database Architecture
- **Migrations (`supabase/migrations/`):** 6 SQL migrations defining 32 tables (`user_profiles`, `audit_logs`, `circulars_notices`, `grievances`, `faculty_leaves`, `notifications`, `student_courses`, `attendance_registers`, `document_certificates`, `registration_applications`, `schools`, `departments`, `programmes`, `telegram_*`, `app_activity_logs`).
- **Edge Functions (`supabase/functions/`):** 5 Deno functions for Telegram (`telegram-connect`, `telegram-connection-status`, `telegram-disconnect`, `telegram-send-message`, `telegram-webhook`).
- **Missing:** `pgvector` extension, `kb_documents`, `kb_chunks`, `chat_conversations`, `chat_messages`, and AI orchestration Edge Functions (`sahayak-chat`, `kb-ingest`).

## 4. Existing Authentication & Authorization
- `UserRole` defines 10 roles (`STUDENT`, `FACULTY`, `COE_STAFF`, `SCHOLAR`, `ADMIN`, `SUPER_ADMIN`, `STAFF`, `GUEST`, `ALUMNI`, `PUBLIC`) with 20 `InstitutionalPermission` flags.
- `supabase/migrations/20261028010000_rls_hardening.sql` enforces fail-closed RLS using `auth.uid()`.
- **Critical Gap:** `GriProvider` switches between local demo accounts (`_availableAccounts`) without real Supabase Auth (`signInWithPassword` / `signOut`), leaving `auth.uid()` as `NULL` in cloud mode.

## 5. Identified Bugs, Missing Functionality & Security Weaknesses
1. **Single Shared Chat History:** `LocalDataStoreService` stores one global `gri_vault_sahayak_messages` key — switching users or logging out does **not** isolate or clear per-user chat histories.
2. **No Cloud Vector RAG / LLM:** No semantic embeddings (`pgvector`) or authenticated Edge Function for dynamic natural-language & Tamil/Tanglish synthesis.
3. **Client-Side Role Switching:** Without backend JWT verification on AI requests, a client-supplied role cannot be trusted for restricted data retrieval.
4. **No Conversation Management:** Missing New Chat, Conversation List, Search, Rename, Delete, Copy AI Response, Retry Failed Request, and Logout memory wipe.

## 6. Recommended Architecture & Implementation Plan
- Add `20261206000000_ai_rag_and_chat_history.sql` (`pgvector`, `kb_documents`, `kb_chunks`, `chat_conversations`, `chat_messages`, fail-closed RLS).
- Build `sahayak-chat` and `kb-ingest` Supabase Edge Functions with JWT verification, role-gated retrieval, prompt-injection wrapping (`<untrusted_context>`), and Gemini/OpenAI-compatible LLM orchestration.
- Upgrade `LocalDataStoreService` (per-user namespaced storage `gri_vault_chats_<userId>`), `SupabaseService` (Auth + Chat CRUD), `SahayakKnowledgeEngine` (bilingual English/Tamil/Tanglish + follow-up context), `GriProvider`, and `AskGriAiScreen`.
- Verify with `flutter analyze`, `flutter test`, and dedicated multi-user/RBAC/bilingual test suites.

