---
name: fpay-integration
description: >-
  Guides end-to-end integration of Fpay.vn (pay.netz.vn) payment reconciliation APIs
  (REST V1/V2/V3, MCP v1.2.0 Dual Endpoint /mcp & /mcp/oauth, unified history polling,
  order matching, idempotent crediting, account/top-up checks, error handling, and
  framework templates for PHP, Laravel, Next.js, Node.js, Python, Go, and Rust). Use
  when integrating Fpay.vn checkout, building polling workers, checking account plan or
  deposit instructions, handling entitlement or IP-whitelist errors, or generating
  backend integration code. Do not use solely for QR image URL formatting (use
  fpay-qr-engine), webhook signature verification (use fpay-webhooks), native bank
  session login (use fpay-native-banks), crypto unique-amount sessions (use
  fpay-crypto-usdt), or Cloud Cron scheduling (use fpay-cron-jobs).
---

# Fpay.vn Core Integration (`v1.2.0`)

Fpay.vn (`https://pay.netz.vn`) is a read-only payment reconciliation gateway for Vietnamese banks, e-wallets, multi-chain USDT, Litecoin, and PayPal. All plans charge **0% transaction fee** with fixed monthly pricing.

## Dual MCP Endpoints & 11 Scoped Tools (`v1.2.0`)

- **Hybrid Endpoint (`/mcp`):** `https://pay.netz.vn/mcp` — 7 public tools (`docs_search`, `docs_read`, `check_health_and_plans`, `list_banks`, `generate_qr`, `generate_integration_code`, `verify_webhook_signature`) work with zero auth; 4 authenticated tools (`whoami`, `deposit_info`, `get_transactions`, `verify_payment`) accept `Authorization: Bearer fp_mcp_...` (created at `https://pay.netz.vn/mcp/permissions`) or gateway `X-Fpay-Token` / `X-API-Key`.
- **Strict OAuth 2.1 Endpoint (`/mcp/oauth`):** `https://pay.netz.vn/mcp/oauth` — requires OAuth 2.1 + PKCE `S256` + DCR (RFC 7591) for Claude Connectors, ChatGPT Plugins/Apps, and OAuth MCP clients.
- **Stateless REST Tool Bridge:** `POST https://pay.netz.vn/api/mcp/tools/{tool}` (documented in `https://pay.netz.vn/openapi.json` v1.2.0) lets Custom GPT Actions and HTTP workflows call all 11 tools over plain JSON.
- **Hard-Locked Boundaries:** Fpay MCP is strictly read-only reconciliation, QR/code generation, and self-service top-up guidance. Outbound bank transfers, wallet withdrawals, password/2FA changes, and admin actions are permanently excluded. Legal & permissions: `https://pay.netz.vn/mcp/permissions`, `https://pay.netz.vn/privacy`, `https://pay.netz.vn/terms`.

## Workflow

1. **Confirm live capabilities & account status with MCP first.**
   - Call `check_health_and_plans` (`docs:read`) to verify service health, live plan tiers, and gateway maintenance flags.
   - Call `whoami` (`account:read`) to inspect authenticated account profile, VND wallet balance, active plan expiry, and connected bank/crypto slot counts. If balance is low for plan renewal or Cloud Cron, call `deposit_info` (`account:read`) to retrieve self-hosted NAPAS 247 top-up QR (`FPAYNAP{user_id}`) and 0%-fee USDT BEP-20 deposit instructions.
   - Call `docs_read` (topics: `overview`, `history`, `pricing`) or `generate_integration_code` (`qr:generate`) to pull verified snippets before writing boilerplate.
2. **Choose reconciliation mode.**
   - **Recommended:** Instant push via Fpay Webhooks (see `fpay-webhooks`) paired with a periodic fallback poll via `GET /api/v2/history/{token}` every 15–30 seconds.
   - **Polling-only:** Poll `GET /api/v2/history/{token}` (or bank-specific V2 route) from a backend worker or Fpay Cloud Cron (`fpay-cron-jobs`), never from browser JavaScript.
3. **Render self-hosted checkout QR.**
   - Generate dynamic checkout QR images using `https://pay.netz.vn/qr/{bank}-{accountNo}-compact.png?amount={amount}&addInfo={orderCode}` (or call the `generate_qr` MCP tool).
4. **Match orders safely & credit idempotently.**
   - Filter exclusively for incoming credits (`type === "IN"` and `amount > 0`).
   - Normalize transfer memos to uppercase ASCII alphanumeric before checking the order code (avoid short numeric-only codes; prefer prefixed codes like `DH10248` or `FPAY9021`).
   - Verify `tx.amount >= order.expectedAmount` (or exact match when required).
   - Persist `transactionID` in a `UNIQUE` column and update order/wallet status inside a single atomic DB transaction so retries can never double-credit.
5. **Verify against live or sandbox traffic.**
   - Use `POST /api/v2/sandbox/simulate` or the `verify_payment` / `get_transactions` (`transactions:read`) MCP tools (via OAuth 2.1, scoped `fp_mcp_...` token, or merchant `X-Fpay-Token`) to confirm end-to-end matching.

## Unified V2 History Endpoint

`GET https://pay.netz.vn/api/v2/history/{token}` automatically resolves tokens across all 5 Fpay stores (standard bank gateways, MBBank OpenAPI, Vietcombank Native, VietinBank iPay Native, Crypto/LTC, and PayPal).

| Query Param | Example | Purpose |
| :--- | :--- | :--- |
| `limit` | `20` | Max transactions returned (`1..200`). |
| `startDate` / `endDate` | `2026-12-01` | Inclusive `YYYY-MM-DD` date window. |
| `source` | `all` \| `bep20` \| `pay` | Crypto/Binance source filter. |

```json
{
  "status": "success",
  "bank": "MB",
  "account": "0123456789",
  "transactions": [
    {
      "transactionID": "FT263489012345",
      "amount": 150000,
      "description": "CHUYEN KHOAN DH1024",
      "transactionDate": "14/12/2026 19:20:05",
      "type": "IN"
    }
  ]
}
```

## Error Codes & Production Handling

| Code | HTTP | Cause | Resolution |
| :--- | :--- | :--- | :--- |
| `PLAN_EXPIRED` | `403` | Merchant subscription expired. | Alert ops; call `deposit_info` if top-up is needed and renew at `https://pay.netz.vn/dashboard/billing`. |
| `SLOT_LIMIT_REACHED` | `403` | Active bank/gateway accounts exceed plan slot cap. | Pause unused slots or upgrade plan / add permanent account slot. |
| `IP_NOT_WHITELISTED` | `403` | Server outbound IP is not in the merchant CIDR whitelist. | Add server IPv4/IPv6 CIDR in `https://pay.netz.vn/dashboard/security`. |
| `RATE_LIMITED` | `429` | Polling interval too aggressive. | Respect `Retry-After` with exponential backoff; prefer webhooks over sub-3s loops. |
| `GATEWAY_MAINTENANCE` | `503` | Specific bank rail temporarily paused for maintenance. | Retry with backoff; check `check_health_and_plans` for live gateway status. |

## Security Checklist

- Keep `FPAY_MCP_TOKEN`, `FPAY_TOKEN`, and `FPAY_WEBHOOK_SECRET` strictly in backend environment variables — never expose them in frontend code (`NEXT_PUBLIC_*`, mobile apps, or public repos).
- Enable **IP Whitelist (CIDR)** on production servers for all history endpoints and scope AI tokens strictly at `https://pay.netz.vn/mcp/permissions`.
- Fpay APIs are **read-only** for bank reconciliation; never collect or forward customer bank transfer OTPs in checkout code.
- Never parse `description` with loose substring checks like `"123"`; always use a unique alphanumeric prefix (`DH10248`) and match normalized whole tokens.

## References

- Full REST V1/V2/V3 endpoint matrix, query parameters, and plan limits: [api-endpoints.md](./references/api-endpoints.md)
- Production starter code for PHP, Laravel, Next.js, Node.js, Python, Go, and Rust: [frameworks.md](./references/frameworks.md)
