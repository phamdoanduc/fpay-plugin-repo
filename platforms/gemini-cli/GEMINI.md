# Fpay.vn Gemini CLI Extension Context (`GEMINI.md` · v1.2.0)

Canonical copy lives at [`docs/GEMINI.md`](../../docs/GEMINI.md) and is loaded automatically via `gemini-extension.json` (`"contextFileName": "docs/GEMINI.md"`).

- **Hybrid MCP:** `https://pay.netz.vn/mcp` (7 public tools, zero auth; 4 authenticated tools via `Authorization: Bearer fp_mcp_...` or `X-Fpay-Token`)
- **Strict OAuth 2.1 MCP:** `https://pay.netz.vn/mcp/oauth`
- **AI Permissions & Scoped Tokens:** `https://pay.netz.vn/mcp/permissions`
- **Slash Commands:** `platforms/gemini-cli/commands/fpay/{qr,webhook,integrate,verify}.toml`
- **Hard-Locked Boundaries:** Read-only reconciliation, QR/code generation, and top-up guidance only. Outbound transfers, withdrawals, password/2FA changes, and admin actions are permanently excluded.
- **Legal:** `https://pay.netz.vn/privacy` · `https://pay.netz.vn/terms`
