---
description: Scaffold and verify an HMAC-SHA256 Fpay.vn payment webhook handler with atomic idempotency
argument-hint: "[framework: nextjs|laravel|php|nodejs|python|go|rust] [format: fpay_native|sepay|casso_v1|casso_v2|payos]"
---

Scaffold or audit a production-ready Fpay.vn payment webhook endpoint for: `$ARGUMENTS`

## Workflow
1. Detect the current repository's language and framework (Next.js App Router/Pages, Express/Fastify, Laravel, plain PHP, FastAPI/Django, Go, or Rust) unless explicitly specified in `$ARGUMENTS`.
2. Call Fpay MCP tools to verify current specs before writing code:
   - `docs_read` with topic `webhooks`
   - `generate_integration_code` tailored to the detected framework and webhook format (`fpay_native` by default, or `sepay`, `casso_v1`, `casso_v2`, `payos`).
3. Implement the webhook route with **all** mandatory security guarantees:
   - **Raw body reading:** Read the exact raw request bytes before JSON parsing so HMAC signatures never break on whitespace or key reordering.
   - **Constant-time signature verification:**
     - `fpay_native`: verify `X-Fpay-Signature` (`sha256=HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}")`) with timestamp replay guard (reject skew `> 300s`), plus optional legacy `signature` (`HMAC-SHA256(secret, raw_body)`). Use `crypto.timingSafeEqual`, `hash_equals`, `hmac.compare_digest`, or `subtle::ConstantTimeEq`.
     - `sepay` / `casso_v1` / `casso_v2` / `payos`: verify per exact spec returned by `docs_read("webhooks")`.
   - **Strict DB idempotency:** Enforce a `UNIQUE` constraint on `transactionID` / `reference_code` / `event_id` and credit the order inside a single atomic DB transaction (`INSERT IGNORE` / `ON CONFLICT DO NOTHING` or `SELECT ... FOR UPDATE`).
   - **Environment variables only:** Read `FPAY_WEBHOOK_SECRET` from server-side `.env` (never hardcode or expose via `NEXT_PUBLIC_*`).
4. Provide a quick test snippet showing how to test signature verification with the `verify_webhook_signature` MCP tool or Fpay's webhook replay endpoint (`POST https://pay.netz.vn/api/v2/webhooks/{id}/replay`).
