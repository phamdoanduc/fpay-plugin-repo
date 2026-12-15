# Fpay.vn — n8n, Dify, Flowise, Coze & LangChain Integration Guide (`v1.2.0`)

Connect Fpay.vn's live **Streamable HTTP MCP Server** (`https://pay.netz.vn/mcp` Hybrid or `https://pay.netz.vn/mcp/oauth` OAuth 2.1), **Stateless REST Tool Bridge** (`POST https://pay.netz.vn/api/mcp/tools/{tool}`), or **OpenAPI 3.1.0 Spec** (`https://pay.netz.vn/openapi.json`) to your workflow automation and agent frameworks.

---

## 1. n8n (MCP Client Tool Node)

1. Add an **AI Agent** node and attach the **MCP Client Tool** node.
2. Configure **MCP Client Tool**:
   - **Transport:** `HTTP Streamable` (Streamable HTTP `2025-03-26`)
   - **Endpoint URL:** `https://pay.netz.vn/mcp`
   - **Authentication:** `None` (7 public tools work immediately). For `whoami`, `deposit_info`, `get_transactions`, & `verify_payment`, choose **Bearer Auth** with a scoped AI token (`fp_mcp_...`) created at `https://pay.netz.vn/mcp/permissions` (or **Header Auth** `X-Fpay-Token` for bank gateway tokens).
3. Optional HTTP Request webhook trigger: receive Fpay `fpay_native` webhooks in an **n8n Webhook Node** and verify `X-Fpay-Signature` (`sha256=HMAC-SHA256(secret, "{X-Fpay-Timestamp}.{raw_body}")`) in a Code node before crediting orders.

---

## 2. Dify (MCP Server or Custom OpenAPI Tool)

### Option A — Native MCP (Dify v1.x+)
- Go to **Tools → MCP → Add MCP Server (HTTP)**:
  - **Server URL:** `https://pay.netz.vn/mcp`
  - **Name:** `Fpay.vn`
  - **Server Identifier:** `fpay`
  - Optional header: `Authorization: Bearer fp_mcp_...`

### Option B — Custom OpenAPI Tool
- Go to **Tools → Custom → Create Custom Tool → Import from URL**:
  - **Schema URL:** `https://pay.netz.vn/openapi.json`
  - **Auth:** `None` (public) or `API Key → Header: Authorization` (`Bearer fp_mcp_...`)

---

## 3. Flowise (Custom MCP Node)

Add a **Custom MCP** tool node inside an Agentflow / Tool Agent:

```json
{
  "url": "https://pay.netz.vn/mcp",
  "transport": "streamable-http",
  "headers": {
    "Authorization": "Bearer fp_mcp_OPTIONAL_SCOPED_TOKEN"
  }
}
```

---

## 4. LangChain / LangGraph (Python `langchain-mcp-adapters`)

```python
import asyncio
import os
from langchain_mcp_adapters.client import MultiServerMCPClient

async def main():
    headers = {}
    if token := os.getenv("FPAY_MCP_TOKEN"):
        headers["Authorization"] = f"Bearer {token}"

    client = MultiServerMCPClient(
        {
            "fpay": {
                "transport": "streamable_http",
                "url": "https://pay.netz.vn/mcp",
                "headers": headers,
            }
        }
    )
    tools = await client.get_tools()
    print([t.name for t in tools])

asyncio.run(main())
```

---

## 5. Stateless REST Tool Bridge (Make.com / Zapier / Coze / cURL)

Invoke any of the 11 Fpay MCP tools via plain JSON HTTP POST:

```bash
curl -X POST https://pay.netz.vn/api/mcp/tools/list_banks \
  -H "Content-Type: application/json" \
  -d '{"query":"MB"}'
```

For authenticated tools (`whoami`, `deposit_info`, `get_transactions`, `verify_payment`), pass `-H "Authorization: Bearer fp_mcp_..."`.

Discovery & Legal:
- `https://pay.netz.vn/openapi.json` (OpenAPI 3.1.0 v1.2.0)
- `https://pay.netz.vn/llms.txt` & `https://pay.netz.vn/llms-full.txt`
- `https://pay.netz.vn/.well-known/mcp/server-card.json`
- `https://pay.netz.vn/mcp/permissions` · `https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`
