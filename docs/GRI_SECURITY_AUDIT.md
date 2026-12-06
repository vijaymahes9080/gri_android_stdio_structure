# GRI Chatbot Security Audit

- **Multi-User Isolation:** Enforced at both PostgreSQL RLS (`auth.uid() = user_id` on `chat_conversations` & `chat_messages`) and Flutter local storage (`gri_vault_chats_<userId>`).
- **Prompt Injection Defense:** Both `sahayak-chat` Edge Function and `SahayakKnowledgeEngine` block instruction-override patterns and wrap retrieved context in `<untrusted_context>`.
- **Credential Hygiene:** No `GEMINI_API_KEY` or `SUPABASE_SERVICE_ROLE_KEY` is stored in Flutter code; `clearSensitiveChatOnLogout()` wipes in-memory chat state on logout.
- **Unverified Live Boundary:** Live remote Supabase RLS penetration testing requires active `--dart-define` cloud credentials.

