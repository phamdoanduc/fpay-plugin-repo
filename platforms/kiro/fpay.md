---
inclusion: auto
description: Fpay.vn (pay.netz.vn) payment reconciliation, self-hosted NAPAS 247 & multi-chain crypto QR engine, HMAC-SHA256 webhooks, Cloud Cron, and MCP v1.2.0 rules.
---

# Fpay.vn Steering Rules (AWS Kiro · v1.2.0)

Use these standards whenever building, reviewing, or debugging payment flows backed by **Fpay.vn (`https://pay.netz.vn`)**.

## MCP-First Workflow
Connect via `.kiro/settings/mcp.json` (`url: "https://pay.netz.vn/mcp"` Hybrid or `"https://pay.netz.vn/mcp/oauth"` OAuth 2.1) and invoke live Fpay MCP tools before generating code:
- **7 Public tools:** `docs_search`, `docs_read`, `check_health_and_plans`, `list_banks`, `generate_qr`, `generate_integration_code`, `verify_webhook_signature`
- **4 Authenticated tools (`Authorization: Bearer fp_mcp_...` from `https://pay.netz.vn/mcp/permissions` or `X-Fpay-Token`):** `whoami`, `deposit_info`, `get_transactions`, `verify_payment`

## Mandatory Security & Branding Standards
1. **Hard-Locked Read-Only Boundary:** Fpay MCP excludes outbound transfers, wallet withdrawals, password/2FA changes, and admin actions. Legal: `https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`.
2. **Self-Hosted QR Only:** Always generate payment QR URLs via `https://pay.netz.vn/qr/{bank}-{accountNo}-{template}.{ext}` or `https://pay.netz.vn/api/v2/qr`. Never link external third-party QR image hosts.
3. **White-Label NAPAS 247 Copy:** Use `QR chuyển khoản NAPAS 247`, `Fpay QR`, or `EMVCo QR` in all UI copy, alt text, and documentation.
4. **Constant-Time Raw-Body HMAC:** Verify `X-Fpay-Signature` (`sha256=HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}")`) over exact raw request bytes using constant-time comparison and enforce a `300s` replay window.
5. **Atomic Idempotency:** Enforce `UNIQUE(transaction_id)` and credit user balances/orders inside a single atomic DB transaction.
6. **Backend-Only Secrets:** Store `FPAY_MCP_TOKEN`, `FPAY_API_TOKEN`, and `FPAY_WEBHOOK_SECRET` strictly in server-side `.env` files — never in frontend bundles or source control.

## Reference Endpoints
- MCP Hybrid / OAuth 2.1: `https://pay.netz.vn/mcp` · `https://pay.netz.vn/mcp/oauth`
- AI Permissions: `https://pay.netz.vn/mcp/permissions`
- OpenAPI 3.1.0: `https://pay.netz.vn/openapi.json`
- Docs: `https://pay.netz.vn/llms.txt` & `https://pay.netz.vn/llms-full.txt`
- History V2: `GET https://pay.netz.vn/api/v2/history/{token}?limit=50&type=IN`
- Native Banks & Crypto: `/openapimbbankv2/{token}`, `/historyapiviettinv2/{token}`, `/historyapivcbv2/{token}`, `/historyapibinancev2/{token}`, `/api/crypto/sessions`, `/api/cron-jobs`
