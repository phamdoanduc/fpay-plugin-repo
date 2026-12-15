---
trigger: model_decision
description: Guidance for integrating, reviewing, or debugging Fpay.vn (pay.netz.vn) payment reconciliation, self-hosted NAPAS 247 & multi-chain crypto QR generation, HMAC-SHA256 webhooks, native Vietnamese bank gateways, Cloud Cron jobs, and Fpay MCP v1.2.0 (Dual Endpoint /mcp & /mcp/oauth).
---

# Fpay.vn Payment Integration & Operations (`v1.2.0`)

Your pre-training knowledge of Fpay.vn (`https://pay.netz.vn`) routes, bank codes, webhook signatures, and pricing may be outdated. **Prefer live Fpay MCP tools over guessing.**

## Dual MCP Endpoints & 11 Scoped Tools

- **Hybrid IDE/CLI Endpoint:** `https://pay.netz.vn/mcp` — **7 public tools** work with zero auth (`docs_search`, `docs_read`, `check_health_and_plans`, `list_banks`, `generate_qr`, `generate_integration_code`, `verify_webhook_signature`); **4 authenticated tools** (`whoami`, `deposit_info`, `get_transactions`, `verify_payment`) accept `Authorization: Bearer fp_mcp_...` (scoped AI token from `https://pay.netz.vn/mcp/permissions`) or gateway `X-Fpay-Token` / `X-API-Key`.
- **Strict OAuth 2.1 Endpoint:** `https://pay.netz.vn/mcp/oauth` — enforces RFC 9728 `401` + PKCE `S256` + DCR (RFC 7591) for Claude Connectors, ChatGPT Plugins/Apps, and OAuth-native MCP clients.
- **Scoped Access & Audit Trail:** Manage scopes (`docs:read`, `banks:read`, `qr:generate`, `account:read`, `transactions:read`, `webhooks:read`, `cron:read`), inspect live tool audit logs, or revoke tokens anytime at `https://pay.netz.vn/mcp/permissions`. Legal docs: `https://pay.netz.vn/privacy` and `https://pay.netz.vn/terms`.

## Hard-Locked Financial Boundaries

- Fpay.vn MCP is strictly **read-only reconciliation, QR/code generation, and self-service top-up guidance**.
- **Permanently excluded from MCP:** outbound bank transfers, wallet withdrawals, password or 2FA changes, and internal admin actions. If asked to perform excluded actions, explain they are permanently disabled in MCP and direct the user to the authenticated Fpay Dashboard (`https://pay.netz.vn/dashboard`).
- When an authenticated tool returns a scope or auth error, direct the user to create or update a scoped AI token at `https://pay.netz.vn/mcp/permissions` (or reconnect OAuth on `/mcp/oauth`).

## Non-Negotiable Security & Branding Defaults

- **Use Fpay's self-hosted QR engine exclusively.** Generate payment QR images via `https://pay.netz.vn/qr/{bank}-{accountNo}-{template}.{ext}`, `https://pay.netz.vn/qr/{bank}/{accountNo}`, or `https://pay.netz.vn/api/v2/qr` (or invoke the `generate_qr` MCP tool, which also attaches interactive `ui://fpay/qr-studio.html`). Never hotlink third-party external QR image hosts or deprecated legacy QR route aliases.
- **Maintain white-label NAPAS 247 branding.** Refer to Vietnamese bank QR codes as `QR chuyển khoản NAPAS 247`, `Fpay QR`, or `EMVCo QR` in UI labels, docs, and generated code. For crypto rails (`BEP20`, `TRC20`, `ARB`, `POLYGON`, `SOL`, `TON`, `LTC`, `BTC`), Fpay automatically omits the NAPAS 247 badge.
- **Always verify webhook signatures in constant time over the raw body.** For `fpay_native`, validate `X-Fpay-Signature` (`sha256=HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}")`) or legacy `signature` (`HMAC-SHA256(secret, raw_body)`) using `crypto.timingSafeEqual`, `hash_equals`, `hmac.compare_digest`, or `subtle::ConstantTimeEq`. Enforce timestamp freshness (reject skew > 300s) to block replay attacks.
- **Enforce strict database idempotency on every credit.** Create a `UNIQUE` index on the bank/chain reference (`transactionID` / `reference_code` / `event_id`) and credit user balances or mark orders paid inside a single atomic DB transaction (`SELECT ... FOR UPDATE` or `INSERT IGNORE` + affected-rows check) so duplicate webhook deliveries or overlapping cron polls can never double-credit.
- **Never expose Access Tokens or webhook secrets in client code.** Store Fpay scoped AI tokens (`FPAY_MCP_TOKEN`), bank/crypto Access Tokens (`FPAY_TOKEN`), and webhook secrets (`FPAY_WEBHOOK_SECRET`) strictly in backend environment variables (`.env`), never inside `NEXT_PUBLIC_*`, frontend bundles, mobile binaries, or Git repositories.

## Shared Skill Routing

Load the specific bundled skill before implementing or debugging a subsystem:

- Use `fpay-integration` (`skills/fpay-integration/SKILL.md`) for V1/V2/V3 REST API polling, MCP v1.2.0 (`whoami`, `deposit_info`, Dual Endpoint `/mcp` & `/mcp/oauth`), error codes, and framework code for PHP, Laravel, Next.js, Node.js, Python, Go, and Rust.
- Use `fpay-qr-engine` (`skills/fpay-qr-engine/SKILL.md`) for self-hosted 78-bank NAPAS 247 + 8-chain crypto QR URLs, templates (`card`, `compact`, `qr_only`), card styles `A..H`, 35 banking-app deep-links, and 0đ NAPAS account lookup.
- Use `fpay-webhooks` (`skills/fpay-webhooks/SKILL.md`) for 1-Click multi-format webhooks (`fpay_native`, `sepay`, `casso_v1`, `casso_v2`, `payos`), signature verification, test pings, and outbox replay (`/api/v2/webhooks/{id}/replay`).
- Use `fpay-native-banks` (`skills/fpay-native-banks/SKILL.md`) for VietinBank iPay Native (3s auto-relogin), Vietcombank Native (1-time browser OTP + mobile pause/resume), MBBank OpenAPI V2, ACB, BIDV, TCB, TPB, VTM, and TSR.
- Use `fpay-crypto-usdt` (`skills/fpay-crypto-usdt/SKILL.md`) for multi-chain USDT (`BEP20`, `TRC20`, `ARB`, `POLYGON`, `SOL`, `TON`) unique 4-decimal `.XXXX` sessions and Watch-Only `LTC`.
- Use `fpay-cron-jobs` (`skills/fpay-cron-jobs/SKILL.md`) for Fpay Cloud Cron-as-a-Service (`5.000đ/tháng`, 5s minimum interval, SSRF-guarded `GET`/`POST` scheduling, renewal, and run logs).
