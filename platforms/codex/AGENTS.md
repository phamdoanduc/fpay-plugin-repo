# AGENTS.md — Fpay.vn Payment Integration & Operations (OpenAI Codex CLI · v1.2.0)

This guide defines mandatory engineering standards whenever working on **Fpay.vn (`https://pay.netz.vn`)** payment integrations, self-hosted NAPAS 247 / crypto QR engines, HMAC webhooks, or Cloud Cron automation.

## MCP-First Verification
Query the `fpay` MCP server (`https://pay.netz.vn/mcp` Hybrid or `https://pay.netz.vn/mcp/oauth` OAuth 2.1, configured in `~/.codex/config.toml` under `[mcp_servers.fpay]` or `.codex-plugin/plugin.json`) before writing integration code:
- **7 Public tools (no token needed on `/mcp`):** `docs_search`, `docs_read`, `check_health_and_plans`, `list_banks`, `generate_qr`, `generate_integration_code`, `verify_webhook_signature`
- **4 Authenticated merchant tools (`Authorization: Bearer fp_mcp_...` from `https://pay.netz.vn/mcp/permissions` or `X-Fpay-Token`):** `whoami`, `deposit_info`, `get_transactions`, `verify_payment`

## Hard-Locked Financial Boundaries
- Fpay MCP is strictly **read-only reconciliation, QR/code generation, and self-service top-up guidance**. Outbound bank transfers, wallet withdrawals, password/2FA changes, and admin actions are permanently excluded. Legal: `https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`.

## Mandatory Guardrails
1. **Self-Hosted QR Only:** Use `https://pay.netz.vn/qr/{bank}-{accountNo}-{template}.{ext}` (`card|compact|qr_only`, `png|svg`) or `https://pay.netz.vn/api/v2/qr`. Never hotlink external QR image domains.
2. **White-Label Branding:** Label Vietnamese bank QR codes as `QR chuyển khoản NAPAS 247`, `Fpay QR`, or `EMVCo QR`.
3. **Raw-Body Constant-Time HMAC:** Verify `X-Fpay-Signature` (`sha256=HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}")`) over exact raw bytes using constant-time comparison and enforce a `300s` timestamp replay window. Support `sepay`, `casso_v1`, `casso_v2`, and `payos` formats via `docs_read("webhooks")` when requested.
4. **Database Idempotency:** Enforce `UNIQUE(transaction_id)` and perform balance/order updates inside a single atomic DB transaction (`INSERT IGNORE` / `ON CONFLICT DO NOTHING` / `SELECT ... FOR UPDATE`).
5. **Secret Hygiene:** Keep `FPAY_MCP_TOKEN`, `FPAY_API_TOKEN`, and `FPAY_WEBHOOK_SECRET` strictly server-side in `.env`. Never expose them to browsers or commit them.

## Live Reference Endpoints
- MCP Hybrid / OAuth 2.1: `https://pay.netz.vn/mcp` · `https://pay.netz.vn/mcp/oauth`
- AI Permissions & Scoped Tokens: `https://pay.netz.vn/mcp/permissions`
- Stateless REST Tool Bridge: `POST https://pay.netz.vn/api/mcp/tools/{tool}`
- OpenAPI 3.1.0: `https://pay.netz.vn/openapi.json`
- Machine Docs: `https://pay.netz.vn/llms.txt` & `https://pay.netz.vn/llms-full.txt`
- History V2: `GET https://pay.netz.vn/api/v2/history/{token}?limit=50&type=IN`
- Native Gateways: `/openapimbbankv2/{token}`, `/historyapiviettinv2/{token}`, `/historyapivcbv2/{token}`, `/historyapibinancev2/{token}`
- USDT Sessions: `POST https://pay.netz.vn/api/crypto/sessions`
- Cloud Cron: `GET|POST https://pay.netz.vn/api/cron-jobs`
