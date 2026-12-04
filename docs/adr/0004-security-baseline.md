# ADR 0004 – Security baseline (Phase 1)

- **Auth:** e-mail + password (bcrypt, cost 12). Session = HS256 JWT in an httpOnly, SameSite=Lax, Secure (prod)
  cookie, 12 h TTL. Every request re-validates the user in the DB (`is_active`, `session_version`), so bumping
  `session_version` revokes all sessions.
- **Authorisation:** permission matrix (`server/auth/permissions.ts`) checked in every API handler and page (DAL);
  `proxy.ts` is only an optimistic redirect.
- **Rate limiting:** login (per IP and per e-mail) and AI (per user). *Limitation:* in-memory per instance —
  replace the store with Redis/Upstash before any public exposure.
- **Input validation:** zod on every API body; uniform error envelope; no stack traces to clients.
- **Audit:** append-only `audit_logs` (DB trigger), including failed and rate-limited logins.
- **Headers:** nosniff, frame DENY, strict referrer policy, permissions policy; `x-powered-by` off; `robots: noindex`.
- **Secrets:** server-only `env()` (zod-validated, `server-only` import guard). No public endpoint exposes formulations.
- **Backups:** rely on Neon point-in-time restore (enable ≥ 7 days retention) plus a scheduled `pg_dump` to S3 (Phase 8).
- **Tenancy:** `company_id` on all business tables; future: Postgres RLS keyed on a session setting.
