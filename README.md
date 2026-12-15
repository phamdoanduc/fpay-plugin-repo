# Fpay.vn Universal AI Plugin & MCP Server (`v1.2.0` · 17+ Ecosystems)

Official multi-ecosystem AI coding plugin, native extension pack, Claude Desktop `.mcpb` bundle, and Dual-Endpoint Streamable HTTP MCP server (`2025-03-26` + OAuth 2.1) for **[Fpay.vn](https://pay.netz.vn)** — Vietnam's high-speed read-only payment reconciliation platform covering **78 NAPAS 247 banks**, **MBBank OpenAPI V2 (1–2s)**, **VietinBank iPay Native (3s auto-relogin)**, **Vietcombank Native**, **multi-chain USDT & Watch-Only LTC**, **1-click multi-format HMAC webhooks**, **self-hosted QR generation**, and **Cloud Cron**.

Tích hợp thanh toán chuyển khoản ngân hàng Việt Nam (78 ngân hàng NAPAS 247), mã QR chuyển khoản tự chủ `https://pay.netz.vn/qr/...`, Webhook HMAC-SHA256 đa định dạng, USDT đa chuỗi & Cloud Cron ngay trong mọi AI IDE, CLI Agent, ChatGPT, Claude và nền tảng tự động hóa.

---

## Quick Install by Ecosystem

### Claude Code Marketplace (1-Step Install)

```bash
/plugin install fpay --marketplace phamdoanduc/fpay-plugin-repo
```

Or register the hosted MCP server directly:

```bash
claude mcp add --transport http fpay https://pay.netz.vn/mcp
```

### Claude Desktop (`.mcpb` Zero-Dependency Extension or Native Connector)

- **One-Click Desktop Extension:** Download [`fpay.mcpb`](https://pay.netz.vn/plugin/fpay.mcpb) and double-click to install (zero-dependency Node 18+ bridge to `https://pay.netz.vn/mcp`; 7 public tools work with zero config, optional `FPAY_MCP_TOKEN` unlocks account & transaction tools).
- **Claude Web / Desktop Connectors (OAuth 2.1):** Add custom connector URL `https://pay.netz.vn/mcp/oauth`.

### 1-Click Deep-Link Install (Cursor & VS Code)

Connect directly to `https://pay.netz.vn/mcp` with zero authentication (7 of 11 tools are public):

- **Add to Cursor (Web / Native):**
  - Web launcher: [`https://cursor.com/install-mcp?name=fpay&config=...`](https://cursor.com/install-mcp?name=fpay&config=eyJ1cmwiOiJodHRwczovL3BheS5uZXR6LnZuL21jcCJ9)
  - Native URI: `cursor://anysphere.cursor-deeplink/mcp/install?name=fpay&config=eyJ1cmwiOiJodHRwczovL3BheS5uZXR6LnZuL21jcCJ9`
- **Add to VS Code (Stable):**
  - Web redirector: [`https://vscode.dev/redirect/mcp/install?...`](https://vscode.dev/redirect/mcp/install?name=fpay&config=%7B%22type%22%3A%22http%22%2C%22url%22%3A%22https%3A%2F%2Fpay.netz.vn%2Fmcp%22%7D)
  - Native URI: `vscode:mcp/install?%7B%22name%22%3A%22fpay%22%2C%22type%22%3A%22http%22%2C%22url%22%3A%22https%3A%2F%2Fpay.netz.vn%2Fmcp%22%7D`
- **Add to VS Code Insiders:**
  - Web redirector: [`https://insiders.vscode.dev/redirect/mcp/install?...`](https://insiders.vscode.dev/redirect/mcp/install?name=fpay&config=%7B%22type%22%3A%22http%22%2C%22url%22%3A%22https%3A%2F%2Fpay.netz.vn%2Fmcp%22%7D&quality=insiders)
  - Native URI: `vscode-insiders:mcp/install?%7B%22name%22%3A%22fpay%22%2C%22type%22%3A%22http%22%2C%22url%22%3A%22https%3A%2F%2Fpay.netz.vn%2Fmcp%22%7D`

---

## Universal 1-Line Installer (`install.ps1` & `install.sh`)

Non-destructive JSON/TOML merging — preserves every existing MCP server, automatically creates timestamped `.bak` backups before editing existing configs, and **never modifies Antigravity's `config.json`**.

### Default Install (Antigravity — MCP + 6 Skills + Rules + QR Studio UI)

```powershell
# Windows (PowerShell)
irm https://pay.netz.vn/plugin/install.ps1 | iex
```

```bash
# macOS / Linux (Bash)
curl -fsSL https://pay.netz.vn/plugin/install.sh | bash
```

### Auto-Detect All Installed AI IDEs & CLI Agents (`--target auto`)

```powershell
# Windows — automatically detects & configures every installed AI tool on this machine
$env:FPAY_PLUGIN_TARGET='auto'; irm https://pay.netz.vn/plugin/install.ps1 | iex
```

```bash
# macOS / Linux — automatically detects & configures every installed AI tool
curl -fsSL https://pay.netz.vn/plugin/install.sh | bash -s -- --target auto
```

### Supported Target Flags (`-Target` / `--target` / `FPAY_PLUGIN_TARGET`)

| Target Flag | Scope |
| :--- | :--- |
| `antigravity` *(default)* | Full Antigravity plugin at `~/.gemini/config/plugins/fpay` |
| `auto` | Auto-detects installed AI IDEs/agents and configures all detected targets |
| `all` | Configures all 17 supported desktop/CLI targets at once |
| `gemini-cli` | Gemini CLI extension (`~/.gemini/extensions/fpay` with `gemini-extension.json` `httpUrl` + `docs/GEMINI.md` + TOML slash commands) |
| `claude-code` *(alias: `claude`)* | Claude Code plugin, 6 skills, 4 slash commands (`/fpay-*`), and `claude mcp add` |
| `claude-desktop` | Claude Desktop `claude_desktop_config.json` (`mcp-remote` bridge; `.mcpb` bundle also available) |
| `cursor` | Cursor `~/.cursor/mcp.json`, plugin bundle & `~/.cursor/rules/fpay.mdc` |
| `vscode` | VS Code / GitHub Copilot user `mcp.json` (`"servers"`) |
| `windsurf` | Windsurf `~/.codeium/windsurf/mcp_config.json` (`serverUrl`) |
| `codex` | OpenAI Codex CLI `~/.codex/config.toml` (`[mcp_servers.fpay]`) |
| `cline` | Cline `cline_mcp_settings.json` (`type: "streamableHttp"`) |
| `roo-code` | Roo Code `mcp_settings.json` / `.roo/mcp.json` (`type: "streamable-http"`) |
| `opencode` | OpenCode `~/.config/opencode/opencode.json` (`type: "remote"`) |
| `kiro` | AWS Kiro `~/.kiro/settings/mcp.json` + `~/.kiro/steering/fpay.md` |
| `continue` | Continue.dev `~/.continue/mcpServers/fpay.yaml` (`schema: v1`) |
| `zed` | Zed Editor `settings.json` (`context_servers.fpay.url`) |
| `trae` | ByteDance Trae `~/.trae/mcp.json` |
| `jetbrains` | JetBrains AI Assistant / Junie `~/.junie/mcp/mcp.json` |
| `amp` | Sourcegraph Amp `~/.config/amp/settings.json` (`amp.mcpServers`) |

> Combine targets with commas (`--target antigravity,cursor,vscode`) or preview safely with `--dry-run` / `-DryRun`.

---

## Complete 17+ Platform Config & Adapter Matrix

| Platform | Category | Drop-In Config / Manifest | Instruction Adapter / Rules | Native CLI / Shortcut |
| :--- | :--- | :--- | :--- | :--- |
| **Antigravity** | AI IDE | [`plugin.json`](./plugin.json) + [`mcp_config.json`](./mcp_config.json) | [`rules/fpay.md`](./rules/fpay.md) + `skills/` | `irm https://pay.netz.vn/plugin/install.ps1 \| iex` |
| **Cursor** | AI IDE | [`.cursor-plugin/plugin.json`](./.cursor-plugin/plugin.json) + [`platforms/cursor/mcp.json`](./platforms/cursor/mcp.json) | [`platforms/cursor/fpay.mdc`](./platforms/cursor/fpay.mdc) | [1-Click Add to Cursor](https://cursor.com/install-mcp?name=fpay&config=eyJ1cmwiOiJodHRwczovL3BheS5uZXR6LnZuL21jcCJ9) |
| **VS Code & Copilot** | AI IDE | [`platforms/vscode/mcp.json`](./platforms/vscode/mcp.json) (`"servers"`) | [`platforms/vscode/copilot-instructions.md`](./platforms/vscode/copilot-instructions.md) | [1-Click Add to VS Code](https://vscode.dev/redirect/mcp/install?name=fpay&config=%7B%22type%22%3A%22http%22%2C%22url%22%3A%22https%3A%2F%2Fpay.netz.vn%2Fmcp%22%7D) |
| **Windsurf** | AI IDE | [`platforms/windsurf/mcp_config.json`](./platforms/windsurf/mcp_config.json) (`serverUrl`) | [`platforms/windsurf/.windsurfrules`](./platforms/windsurf/.windsurfrules) | `--target windsurf` |
| **AWS Kiro** | AI IDE | [`platforms/kiro/mcp.json`](./platforms/kiro/mcp.json) | [`platforms/kiro/fpay.md`](./platforms/kiro/fpay.md) | `--target kiro` |
| **ByteDance Trae** | AI IDE | [`platforms/trae/mcp.json`](./platforms/trae/mcp.json) | — | `--target trae` |
| **JetBrains AI / Junie** | AI IDE | [`platforms/jetbrains/mcp.json`](./platforms/jetbrains/mcp.json) | — | `--target jetbrains` |
| **Zed Editor** | AI IDE | [`platforms/zed/settings.json`](./platforms/zed/settings.json) (`context_servers`) | — | `--target zed` |
| **Claude Code** | CLI Agent | [`.claude-plugin/plugin.json`](./.claude-plugin/plugin.json), [`marketplace.json`](./.claude-plugin/marketplace.json), [`platforms/claude-code/.mcp.json`](./platforms/claude-code/.mcp.json) | [`platforms/claude-code/CLAUDE.md`](./platforms/claude-code/CLAUDE.md) + `platforms/claude-code/commands/` | `/plugin install fpay --marketplace phamdoanduc/fpay-plugin-repo` |
| **Gemini CLI** | CLI Agent | [`gemini-extension.json`](./gemini-extension.json) (`httpUrl`) | [`docs/GEMINI.md`](./docs/GEMINI.md) + `platforms/gemini-cli/commands/` | `gemini mcp add --transport http fpay https://pay.netz.vn/mcp` |
| **OpenAI Codex App/CLI** | App & CLI | [`.codex-plugin/plugin.json`](./.codex-plugin/plugin.json) + [`platforms/codex/config.toml`](./platforms/codex/config.toml) | [`platforms/codex/AGENTS.md`](./platforms/codex/AGENTS.md) | `codex mcp add fpay --url https://pay.netz.vn/mcp` |
| **Cline** | IDE Agent | [`platforms/cline/cline_mcp_settings.json`](./platforms/cline/cline_mcp_settings.json) (`streamableHttp`) | [`platforms/cline/.clinerules`](./platforms/cline/.clinerules) | `--target cline` |
| **Roo Code** | IDE Agent | [`platforms/roo-code/mcp_settings.json`](./platforms/roo-code/mcp_settings.json) (`streamable-http`) | — | `--target roo-code` |
| **OpenCode** | CLI Agent | [`platforms/opencode/opencode.json`](./platforms/opencode/opencode.json) (`type: "remote"`) | — | `opencode mcp add fpay --url https://pay.netz.vn/mcp` |
| **Continue.dev** | IDE Agent | [`platforms/continue/fpay.yaml`](./platforms/continue/fpay.yaml) (`schema: v1`) | — | `--target continue` |
| **Sourcegraph Amp** | CLI Agent | [`platforms/amp/settings.json`](./platforms/amp/settings.json) (`amp.mcpServers`) | — | `amp mcp add fpay https://pay.netz.vn/mcp` |
| **Claude Desktop / Web** | Chat App | [`platforms/claude-desktop/manifest.json`](./platforms/claude-desktop/manifest.json) (`.mcpb`) + [`claude_desktop_config.json`](./platforms/claude-desktop/claude_desktop_config.json) | — | Download `fpay.mcpb` or OAuth `https://pay.netz.vn/mcp/oauth` |
| **ChatGPT Apps & Custom GPT** | Chat App | [`platforms/chatgpt/README.md`](./platforms/chatgpt/README.md) | — | OAuth `/mcp/oauth` or OpenAPI `/openapi.json` |
| **n8n / Dify / Flowise / LangChain** | Automation | [`platforms/n8n-dify/README.md`](./platforms/n8n-dify/README.md) | — | MCP `/mcp` or REST Bridge `/api/mcp/tools/{tool}` |

---

## Dual MCP Endpoints & AI Discovery (`v1.2.0`)

| Endpoint | Standard | Purpose |
| :--- | :--- | :--- |
| `https://pay.netz.vn/mcp` | Streamable HTTP MCP (`2025-03-26`, Hybrid) | IDE/CLI endpoint: 7 public tools zero auth + 4 authenticated tools via Bearer `fp_mcp_...` or `X-Fpay-Token` |
| `https://pay.netz.vn/mcp/oauth` | Streamable HTTP MCP (Strict OAuth 2.1 + PKCE `S256`) | Claude Connectors, ChatGPT Plugins/Apps, and OAuth-native MCP clients (RFC 9728 `401` + RFC 7591 DCR) |
| `https://pay.netz.vn/mcp/permissions` | AI Permissions Console | Mint scoped `fp_mcp_...` tokens, edit live OAuth/manual scopes, view audit logs, or revoke instantly |
| `https://pay.netz.vn/api/mcp/tools/{tool}` | Stateless REST Tool Bridge | Plain JSON HTTP POST bridge for all 11 MCP tools (ChatGPT Custom GPT Actions, Make, Zapier, cURL) |
| `https://pay.netz.vn/openapi.json` | OpenAPI `3.1.0` (`v1.2.0`) | Full REST + MCP Tool Bridge OpenAPI spec (`OAuth2`, `BearerAuth`, `ApiKeyAuth`) |
| `https://pay.netz.vn/.well-known/oauth-protected-resource/mcp/oauth` | RFC 9728 | OAuth 2.1 Protected Resource discovery |
| `https://pay.netz.vn/.well-known/oauth-authorization-server` | RFC 8414 | OAuth 2.1 Authorization Server & DCR metadata |
| `https://pay.netz.vn/.well-known/mcp/server-card.json` | MCP Server Card (SEP-1649/2127) | Automated MCP registry & agent discovery (`v1.2.0`) |
| `https://pay.netz.vn/llms.txt` & `/llms-full.txt` | `llms.txt` (`v1.2.0`) | Concise index & complete LLM-optimized Fpay.vn reference |
| `https://pay.netz.vn/plugin/server.json` | Official MCP Registry (`2025-12-11`) | Registry descriptor (`vn.netz.pay/fpay` v1.2.0) |

---

## Scoped Authentication & Hard-Locked Financial Boundaries

- **Public Tools (7/11 on `/mcp`):** `docs_search`, `docs_read`, `check_health_and_plans`, `list_banks`, `generate_qr`, `generate_integration_code`, `verify_webhook_signature` require **no token**.
- **Authenticated Account & Transaction Tools (4/11):** `whoami`, `deposit_info`, `get_transactions`, `verify_payment` authenticate via:
  1. **OAuth 2.1 + PKCE `S256`** on `https://pay.netz.vn/mcp/oauth`, **or**
  2. **Scoped AI Token** (`Authorization: Bearer fp_mcp_...`) created at [pay.netz.vn/mcp/permissions](https://pay.netz.vn/mcp/permissions), **or**
  3. **Merchant Gateway Token** (`X-Fpay-Token` header or runtime `token` parameter) for `get_transactions` & `verify_payment`.
- **Hard-Locked Read-Only Boundaries:** Fpay.vn MCP never initiates outbound bank transfers, wallet withdrawals, password changes, 2FA disabling, or admin mutations. Every authenticated tool call is recorded in the user's audit log at `/mcp/permissions`.

---

## All 11 Hosted MCP Tools (`v1.2.0`)

| Tool | Scope | Auth (`/mcp`) | Description |
| :--- | :--- | :--- | :--- |
| `docs_search` | `docs:read` | Public | Search all 10 Fpay.vn documentation topics by keyword. |
| `docs_read` | `docs:read` | Public | Read authoritative Markdown docs (`overview`, `qr`, `history`, `webhooks`, `vcb`, `vietinbank`, `mbbank_openapi`, `usdt_bep20`, `cron`, `pricing`). |
| `check_health_and_plans` | `docs:read` | Public | Live server & MariaDB health probe, p99 latency, active gateway status, and current pricing tiers. |
| `list_banks` | `banks:read` | Public | Browse all 78 Vietnamese NAPAS 247 banks (BINs, codes, logos) + 8 crypto rails + Fpay gateway speeds. |
| `generate_qr` | `qr:generate` | Public + UI | Generate self-hosted `https://pay.netz.vn/qr/...` URLs, `<img>` embed, EMVCo payload/CRC16, and interactive **Fpay QR Studio** preview (`ui://fpay/qr-studio.html`). |
| `generate_integration_code` | `qr:generate` | Public | Generate production code for Laravel, PHP, Next.js, Node.js, Python, Go, or Rust (QR, webhooks, polling, USDT BEP-20, full flow). |
| `verify_webhook_signature` | `qr:generate` | Public | Compute and verify signatures in constant time for `fpay_native`, `sepay`, `casso_v1`, `casso_v2`, and `payos`. |
| `whoami` | `account:read` | Scoped Token / OAuth | Return authenticated profile, VND wallet balance, active plan & expiry, and connected bank/crypto slot count (zero secrets exposed). |
| `deposit_info` | `account:read` | Scoped Token / OAuth | Return official receiving bank(s), memo `FPAYNAP{user_id}`, self-hosted top-up QR URL, and 0%-fee USDT BEP-20 deposit instructions. |
| `get_transactions` | `transactions:read` | Scoped Token / OAuth / `X-Fpay-Token` | Query recent incoming/outgoing transactions across Bank, OpenAPI, Native VCB/VietinBank, Crypto/LTC, and PayPal stores. |
| `verify_payment` | `transactions:read` | Scoped Token / OAuth / `X-Fpay-Token` | Verify whether a specific order memo + minimum/exact amount has been paid. |

> Additional scopes reserved in `/mcp/permissions`: `webhooks:read`, `cron:read`.

### 6 Bundled Skills (`skills/`)

| Skill | Purpose |
| :--- | :--- |
| [`fpay-integration`](./skills/fpay-integration/SKILL.md) | REST V1/V2/V3 architecture, Dual MCP v1.2.0 (`whoami`, `deposit_info`), error codes, idempotent crediting & 7 framework guides. |
| [`fpay-qr-engine`](./skills/fpay-qr-engine/SKILL.md) | Self-hosted 78-bank NAPAS 247 & 8-chain crypto QR engine, templates, styles `A..H`, 35 deep-links & 0đ lookup. |
| [`fpay-webhooks`](./skills/fpay-webhooks/SKILL.md) | 1-Click multi-format webhooks (`fpay_native`, `sepay`, `casso_v1`, `casso_v2`, `payos`), HMAC verification & replay. |
| [`fpay-native-banks`](./skills/fpay-native-banks/SKILL.md) | VietinBank iPay Native (3s auto-relogin), Vietcombank Native (browser OTP + mobile pause/resume), MBBank OpenAPI V2, ACB, BIDV, TCB, TPB, VTM, TSR. |
| [`fpay-crypto-usdt`](./skills/fpay-crypto-usdt/SKILL.md) | Multi-chain USDT (`BEP20`, `TRC20`, `ARB`, `POLYGON`, `SOL`, `TON`) unique `.XXXX` TTL sessions & Watch-Only `LTC`. |
| [`fpay-cron-jobs`](./skills/fpay-cron-jobs/SKILL.md) | Cloud Cron-as-a-Service (`5.000đ/tháng`, min 5s interval, SSRF-guarded runner). |

---

## Publishing & Support

- See [`PUBLISHING.md`](./PUBLISHING.md) for store submission workflows (Google Antigravity Partner Form, Official MCP Registry, Cursor Marketplace, OpenAI ChatGPT/Codex Plugin Directory, Anthropic Claude Connectors & `.mcpb`).
- [Plugin Portal](https://pay.netz.vn/plugin) · [AI Permissions](https://pay.netz.vn/mcp/permissions) · [Privacy Policy](https://pay.netz.vn/privacy) · [Terms of Service](https://pay.netz.vn/terms) · [OpenAPI 3.1.0](https://pay.netz.vn/openapi.json) · [License](./LICENSE)
