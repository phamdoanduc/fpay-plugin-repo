# Publishing Guide — Fpay.vn AI Plugin & MCP Server (`v1.2.0`)

Official multi-store release guide for **Fpay.vn** (`v1.2.0`):
- **Public GitHub Repo:** [https://github.com/phamdoanduc/fpay-plugin-repo](https://github.com/phamdoanduc/fpay-plugin-repo)
- **Official MCP Registry ID:** `vn.netz.pay/fpay` (`server.json` schema `2025-12-11`)
- **Plugin Hub:** [https://pay.netz.vn/plugin](https://pay.netz.vn/plugin)
- **AI Permissions Console:** [https://pay.netz.vn/mcp/permissions](https://pay.netz.vn/mcp/permissions)
- **Legal URLs:** [https://pay.netz.vn/privacy](https://pay.netz.vn/privacy) · [https://pay.netz.vn/terms](https://pay.netz.vn/terms)

---

## 0. Mandatory Pre-Publish Validation Gates

Run all checks before tagging or uploading any store artifact:

```powershell
# 1. Google Antigravity strict validator (MUST return 0 errors, 0 warnings)
C:\Users\Duc\.gemini\bin\agy.exe plugin validate --strict d:\Work\Startup\Fpay.vn\plugin --json
C:\Users\Duc\.gemini\bin\agy.exe plugin validate --strict d:\Work\Startup\Fpay.vn\plugin\dist\fpay-antigravity-marketplace.zip --json

# 2. Anthropic Claude Code validator (MUST pass)
claude plugin validate d:\Work\Startup\Fpay.vn\plugin

# 3. Claude Desktop .mcpb bridge syntax check
node --check d:\Work\Startup\Fpay.vn\plugin\platforms\claude-desktop\server\index.mjs

# 4. Official MCP Registry schema validation (clear proxy env vars on Windows first!)
$env:HTTP_PROXY=''; $env:HTTPS_PROXY=''; $env:NO_PROXY='*'
mcp-publisher validate
```

---

## 1. GitHub Repository Setup (`phamdoanduc/fpay-plugin-repo`) & Gemini CLI Gallery

On [https://github.com/phamdoanduc/fpay-plugin-repo](https://github.com/phamdoanduc/fpay-plugin-repo), open **About (Edit repository details)** and set:
- **Website:** `https://pay.netz.vn/plugin`
- **Topics (all 5 required for automated gallery crawlers):**
  - `gemini-cli-extension` *(automatically indexed by `geminicli.com/extensions`)*
  - `mcp-server` *(indexed by community MCP directories)*
  - `claude-code-plugin`
  - `cursor-plugin`
  - `antigravity-plugin`

Tag the release as `v1.2.0` on branch `main` (ensure `LICENSE` is committed at root and `dist/` is NOT tracked in Git).

---

## 2. Google Antigravity Agent Marketplace (Partner Intake Form)

1. Verify `dist/fpay-antigravity-marketplace.zip` passes `agy plugin validate --strict` with **0 errors, 0 warnings** (`plugin.json` at ZIP root, `dist/` excluded).
2. Submit the **Google Antigravity Partner Form**:
   [https://forms.gle/2EX5RFYPoJe1UgxR9](https://forms.gle/2EX5RFYPoJe1UgxR9)
3. Submission metadata:
   - **Plugin Name (`name`):** `fpay`
   - **Display Name (`displayName`):** `Fpay.vn`
   - **Version:** `1.2.0`
   - **Category / Shelf:** `Business` / `Developer Tools`
   - **MCP Endpoint:** `https://pay.netz.vn/mcp` (Hybrid Streamable HTTP) & `https://pay.netz.vn/mcp/oauth` (Strict OAuth 2.1 + PKCE `S256`)
   - **Repository:** `https://github.com/phamdoanduc/fpay-plugin-repo`
   - **Upload Archive:** `dist/fpay-antigravity-marketplace.zip`

---

## 3. Official MCP Registry (`registry.modelcontextprotocol.io`)

Publishes `vn.netz.pay/fpay` so **VS Code MCP Gallery**, **GitHub MCP Registry**, and **PulseMCP** sync automatically:

1. Generate a temporary Ed25519 key pair (`node -e` with `crypto.generateKeyPairSync("ed25519")`).
2. Add temporary DNS TXT record on `pay.netz.vn` (Cloudflare):
   ```text
   v=MCPv1; k=ed25519; p=<base64-32-byte-public-key>
   ```
3. Clear local proxy environment variables and publish:
   ```powershell
   $env:HTTP_PROXY=''; $env:HTTPS_PROXY=''; $env:NO_PROXY='*'
   mcp-publisher login dns -domain pay.netz.vn -private-key-file <temp.hex>
   mcp-publisher validate
   mcp-publisher publish
   ```
4. Verify live at:
   `https://registry.modelcontextprotocol.io/v0.1/servers/vn.netz.pay%2Ffpay/versions/1.2.0`
5. Immediately clean up: `mcp-publisher logout`, delete temporary private key file, and remove the temporary DNS TXT record.

---

## 4. Cursor Plugin Marketplace (`cursor.com/marketplace/publish`)

1. Sign in at [https://cursor.com/marketplace/publish](https://cursor.com/marketplace/publish).
2. Submit repository URL: `https://github.com/phamdoanduc/fpay-plugin-repo` (contains `.cursor-plugin/plugin.json` `v1.2.0` with inline `mcpServers`, `platforms/cursor/fpay.mdc`, `skills/`, and `LICENSE`).
3. 1-Click deep link is live immediately:
   ```text
   cursor://anysphere.cursor-deeplink/mcp/install?name=fpay&config=eyJ1cmwiOiJodHRwczovL3BheS5uZXR6LnZuL21jcCJ9
   ```

---

## 5. OpenAI ChatGPT & Codex Plugin Directory (`platform.openai.com/plugins`)

1. Complete **Organization / Developer Identity Verification** at `https://platform.openai.com/settings/organization/general`.
2. Upload **`dist/fpay-openai-plugin-v1.2.0.zip`** (strict `agent-plugins.org/schemas/1.0.0` root-level layout):
   - `plugin.json` (`displayName: "Fpay.vn"`, `shortDescription: "Vietnam Bank & USDT Payment"` <= 30 chars, 3 prompts <= 128 chars with no `@`, positive & negative `review.test_cases`)
   - `mcp.json` (`https://pay.netz.vn/mcp/oauth`, `auth.type: "oauth"`, `client.mode: "dcr"`)
   - `assets/logo.png` (`512×512` RGBA transparent PNG) + `assets/icon.png` (`128×128` RGBA transparent PNG)
   - `skills/fpay-integration/SKILL.md` + `LICENSE`
3. Complete domain verification challenge at `https://pay.netz.vn/.well-known/openai-apps-challenge` when prompted by the OpenAI Portal, and provide a zero-balance sandbox test account for human review.
4. **Native Codex App/CLI:** `.codex-plugin/plugin.json` (`v1.2.0`) is bundled at the root of `https://github.com/phamdoanduc/fpay-plugin-repo`.
5. **Immediate Mobile/Web Alternative (ChatGPT Custom GPT Actions):** Import `https://pay.netz.vn/openapi.json` (includes all 11 Stateless REST Tool Bridge operations under `POST /api/mcp/tools/{tool}`).

---

## 6. Anthropic Claude Connectors, Claude Code & Claude Desktop (`.mcpb`)

- **Claude Connectors Directory (`https://claude.ai/directory/manage`):** Requires a paid Claude plan (Pro/Max/Team/Enterprise). Submit:
  - **MCP Server URL:** `https://pay.netz.vn/mcp/oauth` (strict OAuth 2.1 + PKCE `S256` + RFC 7591 DCR)
  - **Privacy Policy:** `https://pay.netz.vn/privacy`
  - **Terms of Service:** `https://pay.netz.vn/terms`
  - **Documentation / Support:** `https://pay.netz.vn/plugin`
- **Claude Desktop (`.mcpb` Extension):** Host `dist/fpay.mcpb` at `https://pay.netz.vn/plugin/fpay.mcpb` for one-click install on macOS, Windows, and Linux (Node 18+ zero-dependency bridge).
- **Claude Code Marketplace:** Works immediately via:
  ```bash
  /plugin install fpay --marketplace phamdoanduc/fpay-plugin-repo
  ```
  Optionally open a PR to `anthropics/claude-plugins-official` referencing `https://github.com/phamdoanduc/fpay-plugin-repo` (`v1.2.0`).
