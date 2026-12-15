---
name: fpay-webhooks
description: >-
  Configures, verifies, debugs, and replays Fpay.vn 1-Click multi-format webhooks
  (fpay_native, sepay, casso_v1, casso_v2, payos), including raw-body constant-time
  HMAC-SHA256/HMAC-SHA512 verification, timestamp replay protection, Standard Webhooks
  headers, test pings, and outbox replay. Use when building webhook receivers, verifying
  X-Fpay-Signature or drop-in plugin signatures, debugging 401/403 webhook failures, or
  replaying missed events. Do not use for polling history APIs (use fpay-integration)
  or generating QR codes (use fpay-qr-engine).
---

# Fpay.vn Multi-Format Webhooks (`v1.2.0`)

Fpay dispatches real-time incoming transaction webhooks via a persistent, retry-backed outbox in 5 drop-in formats so both greenfield apps and existing e-commerce plugins work without custom adapters.

All webhook verification tooling is available on both `https://pay.netz.vn/mcp` (Hybrid — `verify_webhook_signature` & `generate_integration_code` require zero auth) and `https://pay.netz.vn/mcp/oauth` (Strict OAuth 2.1, scopes `qr:generate`, `docs:read`, `webhooks:read`). Manage AI scopes & audit logs at `https://pay.netz.vn/mcp/permissions` (`https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`).

## Workflow

1. **Select the webhook format.**
   - **New integrations:** Use `fpay_native` (timestamp-bound `X-Fpay-Signature: sha256=...`, legacy `signature`, plus Standard Webhooks `webhook-id`/`webhook-timestamp`/`webhook-signature`).
   - **Drop-in existing stores (WooCommerce, Shopify bridges, legacy CMS):** Choose `sepay`, `casso_v1`, `casso_v2`, or `payos` in Dashboard → Bank Account → Webhook Settings.
2. **Capture the exact raw HTTP request body.**
   - Compute HMAC over the unparsed raw UTF-8 request bytes — **never** `JSON.stringify(req.body)` after framework parsing (whitespace or key-order changes invalidate signatures).
3. **Verify signature in constant time + enforce replay window.**
   - Use the `verify_webhook_signature` MCP tool (or `POST https://pay.netz.vn/api/mcp/tools/verify_webhook_signature`) during development to test your secret, headers, and raw JSON payload before deploying.
   - Compare digests with `crypto.timingSafeEqual` (Node), `hash_equals` (PHP), `hmac.compare_digest` (Python), `hmac.Equal` (Go), or `subtle::ConstantTimeEq` (Rust).
   - Reject `X-Fpay-Timestamp` older or newer than `±300s` (5 minutes).
4. **Respond `2xx` quickly and credit idempotently.**
   - Return HTTP `200` within `< 5s` so Fpay's outbox marks delivery succeeded and does not retry.
   - Deduplicate by `UNIQUE(reference_code)` or `UNIQUE(event_id)` inside a single database transaction.
5. **Test & replay failed deliveries.**
   - Use Dashboard **Test Webhook** (or `POST /api/v2/sandbox/simulate`) to send a signed synthetic event.
   - If your server was down during an incident, call `POST /api/v2/webhooks/{id}/replay` (or click Replay in Dashboard Outbox) — idempotent receivers handle replayed events safely.

## Format Verification Matrix

| Format | Primary Auth Header / Field | Signing Algorithm / Check |
| :--- | :--- | :--- |
| `fpay_native` | `X-Fpay-Signature: sha256=<hex>` + `X-Fpay-Timestamp` | `HMAC-SHA256(secret, "{timestamp}.{raw_body}")` (also sends legacy `signature` = `HMAC-SHA256(secret, raw_body)` and Standard Webhooks `webhook-signature: v1,<b64>`). |
| `sepay` | `Authorization: Apikey <32-char alnum>` + `X-SePay-Signature` | Alphanumeric `[A-Za-z0-9]{10,}` API key (no `_` or `-`) + optional `sha256=HMAC-SHA256(secret, "{X-SePay-Timestamp}.{raw_body}")`. |
| `casso_v1` | `secure-token: <secret>` | Constant-time string equality against configured secret (`data` is a JSON array). |
| `casso_v2` | `X-Casso-Signature: t=<13_ms>,v1=<hex>` | `HMAC-SHA512(secret, "{t}.{recursively_sorted_compact_json}")` (`data` is a single object). |
| `payos` | Body field `"signature"` | `HMAC-SHA256(checksumKey, ksort_ampersand_joined_data)` + recognizes `reference: "MA_GIAO_DICH_THU_NGHIEM"` test ping. |

## Common Failure Causes

- **Signature mismatch (`401`):** Middleware parsed JSON before reading raw body, or code forgot to strip the `sha256=` prefix before comparing hex digests.
- **SePay plugin rejects API key:** Key contained underscores or hyphens; Fpay auto-normalizes secrets to strictly alphanumeric `[A-Za-z0-9]{32}` for `Authorization: Apikey <KEY>`.
- **Duplicate balance credits:** Missing `UNIQUE` constraint on transaction reference when an upstream timeout triggered an outbox retry.
- **Outbound SSRF rejection when saving URL:** Webhook target must be a public `https://` endpoint (no `localhost`, RFC1918 private IPs, or link-local metadata addresses).

## References

- Exact JSON payloads, headers, canonical signing rules, and multi-format test vectors: [webhook-formats.md](./references/webhook-formats.md)
