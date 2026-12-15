# Fpay.vn — ChatGPT Plugins, Custom GPT Actions & OpenAPI 3.1.0 Setup (`v1.2.0`)

Connect **ChatGPT Plugins/Apps (OAuth 2.1)**, **ChatGPT Custom GPTs (Web & iOS/Android)**, **OpenAI Responses API**, **Postman**, or any OpenAPI 3.1.0 agent directly to Fpay.vn's live production API.

## 1. Option A — Native OAuth 2.1 MCP Connector (ChatGPT Apps / Plugins)

- **Strict OAuth 2.1 MCP Endpoint:** `https://pay.netz.vn/mcp/oauth`
- **Authorization Metadata (RFC 8414):** `https://pay.netz.vn/.well-known/oauth-authorization-server`
- **Protected Resource Metadata (RFC 9728):** `https://pay.netz.vn/.well-known/oauth-protected-resource/mcp/oauth`
- **Dynamic Client Registration (RFC 7591):** `POST https://pay.netz.vn/oauth/register`
- **Scoped Permissions & Revocation UI:** `https://pay.netz.vn/mcp/permissions`
- **Legal URLs:** `https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`

## 2. Option B — ChatGPT Custom GPT Actions via OpenAPI 3.1.0 + Stateless REST Bridge

Works immediately across ChatGPT Web, iOS, and Android:

```text
https://pay.netz.vn/openapi.json
```

Additional AI discovery endpoints:
- **Stateless REST Tool Bridge (all 11 MCP tools):** `POST https://pay.netz.vn/api/mcp/tools/{tool}`
- **AI Plugin Manifest:** `https://pay.netz.vn/.well-known/ai-plugin.json`
- **MCP Server Card:** `https://pay.netz.vn/.well-known/mcp/server-card.json`
- **LLM Documentation Index:** `https://pay.netz.vn/llms.txt` & `https://pay.netz.vn/llms-full.txt`
- **Privacy Policy URL:** `https://pay.netz.vn/privacy`
- **Terms of Service URL:** `https://pay.netz.vn/terms`

### Step-by-Step Setup in ChatGPT Custom GPT Builder

1. Open **ChatGPT → Explore GPTs → Create → Configure**.
2. Scroll to **Actions** and click **Create new action**.
3. Click **Import from URL** and enter `https://pay.netz.vn/openapi.json`.
4. **Authentication:**
   - Leave as **None** for public operations (`checkHealth`, `getPublicConfig`, `listBanks`, `generateQrMetadata`, `renderQrImage`, and the 7 public `/api/mcp/tools/{tool}` actions).
   - For authenticated account/transaction tools (`whoami`, `deposit_info`, `get_transactions`, `verify_payment`, or history endpoints), choose **API Key → Bearer** with a scoped AI token (`fp_mcp_...`) from `https://pay.netz.vn/mcp/permissions`, or **OAuth 2.1** via `https://pay.netz.vn/oauth/authorize` & `https://pay.netz.vn/oauth/token`.
5. Set **Privacy Policy** to `https://pay.netz.vn/privacy` and click **Save**.

## 3. Recommended Custom GPT System Instructions

```text
You are an Fpay.vn payment integration specialist (v1.2.0).
- Always query live bank catalogs via list_banks and render payment QRs via https://pay.netz.vn/qr/... (never external QR image providers).
- Label Vietnamese bank QR codes as "QR chuyển khoản NAPAS 247" or "Fpay QR".
- Always verify webhook signatures in constant time over the raw request body and enforce UNIQUE(transactionID) database idempotency.
- Never hardcode or expose merchant Access Tokens or webhook secrets in frontend code.
- Explain clearly that outbound transfers, withdrawals, password changes, and 2FA changes are permanently excluded from MCP/AI integrations.
```
