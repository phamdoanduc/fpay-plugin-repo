# CLAUDE.md — Fpay.vn Payment Reconciliation & QR Engineering (`v1.2.0`)

Guidance for Claude Code when integrating, auditing, or troubleshooting **Fpay.vn (`https://pay.netz.vn`)** in this repository.

## MCP Server & Slash Commands

Prefer live Fpay MCP tools (`https://pay.netz.vn/mcp` Hybrid or `https://pay.netz.vn/mcp/oauth` OAuth 2.1, configured via `platforms/claude-code/.mcp.json` or `claude mcp add --transport http fpay https://pay.netz.vn/mcp`) over memorized API routes:

- **7 Public MCP Tools:** `docs_search`, `docs_read`, `check_health_and_plans`, `list_banks`, `generate_qr`, `generate_integration_code`, `verify_webhook_signature`
- **4 Authenticated Account/Transaction Tools (`Authorization: Bearer fp_mcp_...` from `https://pay.netz.vn/mcp/permissions` or `X-Fpay-Token`):** `whoami`, `deposit_info`, `get_transactions`, `verify_payment`
- **Bundled Slash Commands:** `/fpay-qr`, `/fpay-webhook`, `/fpay-integrate`, `/fpay-verify`

## Hard-Locked Financial Boundaries

- Fpay MCP is strictly **read-only reconciliation, QR/code generation, and top-up guidance**. Outbound transfers, withdrawals, password/2FA changes, and admin routes are permanently excluded.
- Legal & Permissions: `https://pay.netz.vn/mcp/permissions` · `https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`.

## Engineering Rules (Non-Negotiable)

- **Self-Hosted QR Engine:** Always generate payment QR URLs via `https://pay.netz.vn/qr/{bank}-{accountNo}-{template}.{ext}` or `https://pay.netz.vn/api/v2/qr`. Never hotlink external QR image providers.
- **White-Label Terminology:** Use `QR chuyển khoản NAPAS 247`, `Fpay QR`, or `EMVCo QR` in UI text, code comments, and docs.
- **Constant-Time Raw-Body HMAC:** For `fpay_native`, verify `X-Fpay-Signature` (`sha256=HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}")`) against the unparsed raw request bytes using constant-time comparison and reject timestamps skewed `> 300s`.
- **Atomic Credit Idempotency:** Enforce `UNIQUE(transaction_id)` in the database and mark orders paid inside one atomic transaction to prevent double-crediting under webhook retries or cron overlaps.
- **Secret Isolation:** Store `FPAY_MCP_TOKEN`, `FPAY_API_TOKEN`, and `FPAY_WEBHOOK_SECRET` exclusively in server-side environment variables; never expose in frontend bundles or version control.

## Reference Routing

- Full API & Framework Guides: `skills/fpay-integration/SKILL.md`
- 78-Bank NAPAS 247 & Crypto QR Engine: `skills/fpay-qr-engine/SKILL.md`
- Multi-Format Webhooks (`fpay_native`, `sepay`, `casso_v1`, `casso_v2`, `payos`): `skills/fpay-webhooks/SKILL.md`
- Native Vietnamese Banks (VietinBank iPay 3s, VCB Native, MBBank OpenAPI V2): `skills/fpay-native-banks/SKILL.md`
- Multi-Chain USDT (`.XXXX` sessions) & Watch-Only LTC: `skills/fpay-crypto-usdt/SKILL.md`
- Cloud Cron (`5.000đ/tháng`, min 5s): `skills/fpay-cron-jobs/SKILL.md`
