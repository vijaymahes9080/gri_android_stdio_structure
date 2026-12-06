# GRI Role-Based Access Control (RBAC)

- **Roles (`lib/models/user_model.dart` & `user_profiles.active_role`):** `STUDENT`, `SCHOLAR`, `FACULTY`, `COE_STAFF`, `ADMIN`, `SUPER_ADMIN`, `STAFF`, `GUEST`, `ALUMNI`, `PUBLIC`.
- **Enforcement:**
  - Client-supplied roles are **never** trusted by `sahayak-chat`; role and `status = 'APPROVED'` are resolved server-side from `user_profiles` using `auth.uid()`.
  - `STUDENT` / `SCHOLAR` can query only their own attendance/courses and public KB; `GUEST` / `PUBLIC` are blocked from personal records.
  - `chat_conversations` and `chat_messages` enforce `auth.uid() = user_id` via Supabase RLS.

