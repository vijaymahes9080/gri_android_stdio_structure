---
name: harness-engineering
description: Systematically design, build, test, evaluate, secure, and continuously improve software development environments and AI agent workflows using reliable engineering harnesses.
---

# Harness Engineering

Enable AI coding agents to systematically design, build, test, evaluate, secure, and continuously improve software development environments using reliable, evidence-based engineering harnesses.

## 1. Operating Workflow

Every execution MUST follow this sequence:

`INSPECT -> PLAN -> DESIGN -> IMPLEMENT -> TEST -> VERIFY -> DOCUMENT`

### Non-Negotiable Rules
- Never assume existing functionality without inspecting the source.
- Preserve working features; avoid unnecessary rewrites.
- Ask before making destructive or high-impact changes.
- Never modify `.env`, secrets, or credentials without explicit permission.
- Verify every important implementation with real tool/command output.
- Report incomplete work, skipped checks, or missing credentials honestly.

---

## 2. Core Capabilities

### A. Repository Intelligence
- Inspect the project structure, dependencies, build configuration, and entry points before editing.
- Trace critical flows end-to-end (`UI -> State -> Service -> API/DB -> UI`).
- Identify technical debt, dead code, missing validation, and architectural weaknesses.

### B. Development Harness
- Establish consistent, repeatable build, lint, format, and test workflows.
- Respect existing project tooling (e.g., `flutter analyze`, `pytest`, `npm test`, `cargo test`, `docker compose`).
- Keep environment configuration reproducible via `.env.example` and documented flags.

### C. AI Agent Harness
- Define clear agent responsibilities, scope boundaries, and tool-use permissions.
- Prevent uncontrolled edits and unnecessary file modifications.
- Separate **Verified Facts**, **Assumptions**, **Recommendations**, and **Unverified Claims**.

### D. Automated Testing & Evaluation
- Cover unit, integration, end-to-end, regression, API, and security testing where applicable.
- Never trust unverified claims; run the actual test suite and build after final edits.
- Track pass/fail counts, compiler/analyzer warnings, and runtime logs.

### E. Security & Reliability
- Enforce least-privilege access, input validation, and fail-closed authorization/RLS.
- Never hardcode secrets, API keys, or tokens.
- Validate dependencies and guard against injection (SQLi, XSS, prompt injection).

### F. Continuous Improvement
- Analyze recurring failures at root cause.
- Refine instructions, scripts, and test harnesses to prevent regressions.

---

## 3. Supported Stacks (Adapt to the Actual Repository)
- **Mobile & Cross-Platform:** Flutter / Dart, Java / Android
- **Backend & APIs:** Python / FastAPI, Node.js / TypeScript, REST, GraphQL
- **Frontend:** React, Next.js
- **Data & Cloud:** PostgreSQL, Supabase, Docker, CI/CD
- **AI Systems:** AI agents, RAG, MCP, LLM evaluation harnesses

---

## 4. Required Output Structure

For each engineering task, report:
1. **Repository Analysis**
2. **Identified Problems**
3. **Proposed Engineering Approach**
4. **Implementation Plan & Files Modified**
5. **Test Execution Results** (exact commands and counts)
6. **Verification Evidence**
7. **Remaining Risks / Unverified Items**

---

## 5. Quality Gate

Before declaring any task complete, verify:
- [ ] Implementation matches requirements.
- [ ] Existing functionality is preserved.
- [ ] Build succeeds.
- [ ] Relevant tests pass after final edits.
- [ ] Security checks are considered (no hardcoded secrets, proper auth/validation).
- [ ] No unauthorized sensitive-file modifications.
- [ ] Documentation is updated where required.
- [ ] Results are supported by actual observed evidence.
