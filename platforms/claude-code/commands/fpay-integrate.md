---
description: Integrate full Fpay.vn bank transfer (NAPAS 247) and/or USDT BEP-20 automated payment reconciliation into the current repository
argument-hint: "[rail: bank|mbbank|vcb|vietinbank|usdt|all] [optional notes]"
---

Design and implement an end-to-end Fpay.vn (`v1.2.0`) payment reconciliation integration in the current repository for: `$ARGUMENTS`

## Workflow
1. **Inspect the workspace:** Identify framework, database/ORM, existing order/wallet tables, and environment configuration (`.env.example`).
2. **Fetch authoritative Fpay specs via MCP (do not guess):**
   - Call `docs_read` for `overview`, `qr`, `webhooks`, and the requested gateway topic (`mbbank_openapi`, `vcb`, `vietinbank`, `usdt_bep20`, `history`, or `cron`).
   - Call `list_banks` if mapping bank codes/BINs and `generate_integration_code` for framework-aligned starter modules.
   - Optionally call `whoami` (if authenticated) to confirm active merchant plan and gateway slot availability.
3. **Implement the complete checkout + reconciliation flow:**
   - **Order creation & QR display:** Generate deterministic transfer memos (e.g., `DH<order_id>`) and render self-hosted Fpay QR URLs (`https://pay.netz.vn/qr/{bank}-{accountNo}-card.png?amount=...&addInfo=...`) — or create a unique `.XXXX` TTL USDT session via `POST https://pay.netz.vn/api/crypto/sessions`.
   - **Primary reconciliation (Webhook):** Add an HMAC-SHA256 verified webhook handler with `UNIQUE(transaction_id)` atomic crediting and replay protection (`<= 300s`).
   - **Fallback reconciliation (Polling / Cloud Cron):** Add a server-side reconciliation worker calling unified V2 history (`GET https://pay.netz.vn/api/v2/history/{token}?limit=50&type=IN`) or gateway-specific routes (`openapimbbankv2`, `historyapiviettinv2`, `historyapivcbv2`, `historyapibinancev2`) with safe error handling (`PLAN_EXPIRED`, `RATE_LIMITED`, `IP_NOT_WHITELISTED`, `GATEWAY_MAINTENANCE`).
   - **Frontend polling status:** Return order status cleanly to the client UI without ever leaking `FPAY_MCP_TOKEN`, `FPAY_API_TOKEN`, or `FPAY_WEBHOOK_SECRET`.
4. **Update `.env.example`** with placeholder keys (`FPAY_API_TOKEN=`, `FPAY_WEBHOOK_SECRET=`, `FPAY_BANK_CODE=`, `FPAY_ACCOUNT_NO=`) and summarize exact next steps to test live.

## Guardrails
- Self-hosted `https://pay.netz.vn/qr/...` URLs only; label bank QR as `QR chuyển khoản NAPAS 247` / `Fpay QR`.
- Zero hardcoded tokens or secrets anywhere in code or docs.
- Atomic idempotent order crediting so webhook + cron overlap can never double-credit.
