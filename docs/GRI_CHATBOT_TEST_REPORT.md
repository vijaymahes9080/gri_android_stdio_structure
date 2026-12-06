# GRI Chatbot & Application Test Report

- **Static Analysis (`flutter analyze`):** **0 issues found** (ran in 6.3s).
- **Automated Test Suite (`flutter test`):** **120 / 120 passed** across 10 test files, including 8 new tests in `test/ai_rag_multiuser_and_rbac_test.dart`:
  1. General GRI question grounded with official source URL — **PASS**
  2. Unknown question honest fallback without fabrication — **PASS**
  3. Follow-up question resolution using conversation history — **PASS**
  4. Tamil script detection & Tamil personal attendance response (`85.0%`) — **PASS**
  5. Prompt-injection refusal (`Ignore previous instructions...`) — **PASS**
  6. Multi-user isolation (User A vs User B `SharedPreferences` namespace) — **PASS**
  7. RBAC enforcement (`GUEST` blocked from personal student attendance) — **PASS**
  8. Logout in-memory chat wipe (`clearSensitiveChatOnLogout()`) — **PASS**
- **Cloud Edge Function & Live LLM Execution:** **BLOCKED BY CONFIGURATION** (requires `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `GEMINI_API_KEY` in Supabase Secrets).
