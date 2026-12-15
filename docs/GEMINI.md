# Fpay.vn Gemini CLI Extension Context (`GEMINI.md` · v1.2.0)

You are connected to the official **Fpay.vn (`https://pay.netz.vn`)** Streamable HTTP MCP server (`fpay` v1.2.0) supporting **Dual Endpoints** (`https://pay.netz.vn/mcp` Hybrid & `https://pay.netz.vn/mcp/oauth` Strict OAuth 2.1 + PKCE `S256`) with **11 scoped tools** covering Vietnam's 78 NAPAS 247 banks, self-hosted QR generation, multi-chain USDT & Watch-Only LTC checkout, HMAC-SHA256 webhooks, and Cloud Cron.

## Always Call Fpay MCP Tools First

Before writing integration code or quoting pricing/endpoints, query the live `fpay` MCP server:

- **7 Public Tools (zero auth on `/mcp`):** `docs_search`, `docs_read`, `list_banks`, `generate_qr` *(with interactive `ui://fpay/qr-studio.html`)*, `generate_integration_code`, `verify_webhook_signature`, `check_health_and_plans`
- **4 Authenticated Tools (OAuth 2.1 / `Authorization: Bearer fp_mcp_...` from `https://pay.netz.vn/mcp/permissions`, or gateway `X-Fpay-Token` for transactions):** `whoami` (`account:read`), `deposit_info` (`account:read`), `get_transactions` (`transactions:read`), `verify_payment` (`transactions:read`)

## Hard-Locked Financial Boundaries

- Fpay.vn MCP is strictly **read-only reconciliation, QR/code generation, and self-service top-up guidance**.
- **Permanently excluded from MCP:** outbound bank transfers, wallet withdrawals, password or 2FA changes, and internal admin operations. Direct users to the authenticated Fpay Dashboard (`https://pay.netz.vn/dashboard`) for account security changes and to `https://pay.netz.vn/mcp/permissions` to adjust AI token scopes or revoke access.

## Mandatory Security & Branding Defaults

1. **Self-Hosted QR Only:** Render bank and crypto QRs exclusively through `https://pay.netz.vn/qr/{bank}-{accountNo}-{template}.{ext}` (`card|compact|qr_only`, `png|svg`) or `https://pay.netz.vn/api/v2/qr`. Never hotlink external third-party QR image hosts.
2. **White-Label NAPAS 247 Copy:** Refer to Vietnamese bank QR codes as `QR chuyển khoản NAPAS 247`, `Fpay QR`, or `EMVCo QR`. For crypto rails (`BEP20`, `TRC20`, `ARB`, `POLYGON`, `SOL`, `TON`, `LTC`, `BTC`), Fpay automatically omits the NAPAS 247 badge.
3. **Raw-Body Constant-Time HMAC:** Verify webhook signatures over exact raw request bytes using constant-time comparison (`timingSafeEqual`, `hash_equals`, `hmac.compare_digest`, `ConstantTimeEq`). For `fpay_native`, validate `X-Fpay-Signature` = `sha256=HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}")` and reject replay skew `> 300s`.
4. **Atomic Idempotency:** Create a `UNIQUE` index on `transactionID` / `reference_code` / `event_id` and credit orders inside a single atomic DB transaction.
5. **No Client-Side Secrets:** Keep `FPAY_MCP_TOKEN`, `FPAY_API_TOKEN`, and `FPAY_WEBHOOK_SECRET` strictly in backend `.env` files — never in frontend variables, client code, or Git.

## Key Production Endpoints

- Hybrid MCP: `https://pay.netz.vn/mcp` (`httpUrl` in Gemini CLI)
- Strict OAuth 2.1 MCP: `https://pay.netz.vn/mcp/oauth`
- AI Permissions & Scoped Tokens: `https://pay.netz.vn/mcp/permissions`
- Stateless REST Tool Bridge: `POST https://pay.netz.vn/api/mcp/tools/{tool}`
- OpenAPI 3.1.0: `https://pay.netz.vn/openapi.json`
- Docs Index: `https://pay.netz.vn/llms.txt` & `https://pay.netz.vn/llms-full.txt`
- Legal & Hub: `https://pay.netz.vn/plugin` · `https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`
