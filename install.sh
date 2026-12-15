#!/usr/bin/env bash
# Official Fpay.vn Universal Multi-Ecosystem AI Plugin & MCP Installer (macOS / Linux · v1.2.0)
# Usage:
#   curl -fsSL https://pay.netz.vn/plugin/install.sh | bash
#   curl -fsSL https://pay.netz.vn/plugin/install.sh | bash -s -- --target auto
#   curl -fsSL https://pay.netz.vn/plugin/install.sh | bash -s -- --target all
#   ./install.sh --target cursor,vscode --source-dir ./plugin --dry-run

set -euo pipefail

TARGET="${FPAY_PLUGIN_TARGET:-antigravity}"
ZIP_URL="${FPAY_PLUGIN_ZIP_URL:-https://pay.netz.vn/plugin/fpay-plugin.zip}"
SOURCE_DIR=""
DRY_RUN=0
MCP_ENDPOINT="https://pay.netz.vn/mcp"
MCP_OAUTH_ENDPOINT="https://pay.netz.vn/mcp/oauth"
TMP_DIR=""
OS_NAME="$(uname -s)"

ALL_CONCRETE_TARGETS="antigravity gemini-cli claude-code claude-desktop cursor vscode windsurf codex cline roo-code opencode kiro continue zed trae jetbrains amp"

usage() {
  cat <<'EOF'
Fpay.vn Universal AI Plugin & MCP Installer (macOS / Linux · v1.2.0)

Options:
  --target, -t <target>   Target ecosystem(s), comma-separated (default: antigravity)
                          Supported: antigravity, auto, all, gemini-cli, claude-code
                          (alias: claude), claude-desktop, cursor, vscode, windsurf,
                          codex, cline, roo-code, opencode, kiro, continue, zed,
                          trae, jetbrains, amp
  --zip-url <url>         Override plugin archive URL
  --source-dir <path>     Install from a local plugin directory
  --dry-run               Preview detected targets & file actions without modifying files
  -h, --help              Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target|-t)
      TARGET="${2:-}"
      shift 2
      ;;
    --zip-url)
      ZIP_URL="${2:-}"
      shift 2
      ;;
    --source-dir)
      SOURCE_DIR="${2:-}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "[fpay-plugin] Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

cleanup() {
  if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT

info() { printf '\033[36m[fpay-plugin]\033[0m %s\n' "$1"; }
ok()   { printf '\033[32m[fpay-plugin]\033[0m %s\n' "$1"; }
warn() { printf '\033[33m[fpay-plugin]\033[0m %s\n' "$1"; }

is_valid_target() {
  case "$1" in
    antigravity|auto|all|gemini-cli|claude-code|claude|claude-desktop|cursor|vscode|windsurf|codex|cline|roo-code|opencode|kiro|continue|zed|trae|jetbrains|amp)
      return 0 ;;
    *)
      return 1 ;;
  esac
}

assert_safe_config_path() {
  case "$1" in
    */.gemini/config/config.json)
      echo "[fpay-plugin] Safety guard: refusing to modify Antigravity config.json ($1)." >&2
      exit 1
      ;;
  esac
}

backup_existing_file() {
  local f="$1"
  if [[ ! -f "$f" ]]; then
    return 0
  fi
  local stamp
  stamp="$(date +%Y%m%d-%H%M%S)"
  local bak="${f}.bak.${stamp}"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    info "[dry-run] Would back up $f -> $bak"
    return 0
  fi
  cp "$f" "$bak"
  info "Backup created: $bak"
}

vscode_user_dir() {
  if [[ "$OS_NAME" == "Darwin" ]]; then
    printf '%s\n' "$HOME/Library/Application Support/Code/User"
  else
    printf '%s\n' "$HOME/.config/Code/User"
  fi
}

claude_desktop_dir() {
  if [[ "$OS_NAME" == "Darwin" ]]; then
    printf '%s\n' "$HOME/Library/Application Support/Claude"
  else
    printf '%s\n' "$HOME/.config/Claude"
  fi
}

resolve_bundle_root() {
  local dir="$1"
  if [[ -f "$dir/plugin.json" ]]; then
    printf '%s\n' "$dir"
    return 0
  fi
  if [[ -f "$dir/fpay/plugin.json" ]]; then
    printf '%s\n' "$dir/fpay"
    return 0
  fi
  local found
  found="$(find "$dir" -maxdepth 2 -type f -name plugin.json | head -n 1 || true)"
  if [[ -n "$found" ]]; then
    dirname "$found"
    return 0
  fi
  echo "[fpay-plugin] Could not locate plugin.json inside '$dir'." >&2
  return 1
}

copy_bundle() {
  local src="$1"
  local dst="$2"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    info "[dry-run] Would copy plugin bundle '$src' -> '$dst'"
    return 0
  fi
  rm -rf "$dst"
  mkdir -p "$dst"
  local item base
  for item in "$src"/* "$src"/.[!.]* "$src"/..?*; do
    [[ -e "$item" ]] || continue
    base="$(basename "$item")"
    if [[ "$base" == "dist" || "$base" == ".git" ]]; then
      continue
    fi
    cp -R "$item" "$dst/$base"
  done
  if [[ ! -f "$dst/plugin.json" ]]; then
    echo "[fpay-plugin] Verification failed: plugin.json missing in '$dst'." >&2
    exit 1
  fi
}

merge_json_section() {
  local json_file="$1"
  local section_key="$2"
  local server_name="$3"
  local server_json="$4"
  local schema_url="${5:-}"

  assert_safe_config_path "$json_file"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    if [[ -f "$json_file" ]]; then
      info "[dry-run] Would merge into existing JSON (with .bak): $json_file ($section_key.$server_name)"
    else
      info "[dry-run] Would create new JSON: $json_file ($section_key.$server_name)"
    fi
    return 0
  fi

  mkdir -p "$(dirname "$json_file")"

  if command -v python3 >/dev/null 2>&1; then
    if [[ -f "$json_file" ]]; then
      backup_existing_file "$json_file"
    fi
    local rc=0
    python3 - "$json_file" "$section_key" "$server_name" "$server_json" "$schema_url" <<'PYEOF' || rc=$?
import json, pathlib, sys

path = pathlib.Path(sys.argv[1])
section_key = sys.argv[2]
server_name = sys.argv[3]
server_cfg = json.loads(sys.argv[4])
schema_url = sys.argv[5]

data = {}
if path.exists():
    raw = path.read_text(encoding="utf-8").strip()
    if raw:
        try:
            parsed = json.loads(raw)
            if not isinstance(parsed, dict):
                raise ValueError("Root JSON is not an object")
            data = parsed
        except Exception as exc:
            print(f"[fpay-plugin] Skipped modifying '{path}' (JSONC/invalid JSON preserved untouched: {exc})", file=sys.stderr)
            sys.exit(2)

if schema_url and "$schema" not in data:
    data = {"$schema": schema_url, **data}

section = data.get(section_key)
if not isinstance(section, dict):
    section = {}
section[server_name] = server_cfg
data[section_key] = section
path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PYEOF
    if [[ "$rc" -eq 2 ]]; then
      warn "Original '$json_file' kept intact. Add under \"$section_key\": \"$server_name\": $server_json"
      return 1
    elif [[ "$rc" -ne 0 ]]; then
      return "$rc"
    fi
  elif [[ ! -f "$json_file" ]]; then
    if [[ -n "$schema_url" ]]; then
      printf '{\n  "$schema": "%s",\n  "%s": {\n    "%s": %s\n  }\n}\n' "$schema_url" "$section_key" "$server_name" "$server_json" > "$json_file"
    else
      printf '{\n  "%s": {\n    "%s": %s\n  }\n}\n' "$section_key" "$server_name" "$server_json" > "$json_file"
    fi
  else
    warn "python3 not found; keeping existing '$json_file' untouched. Add under \"$section_key\": \"$server_name\": $server_json"
    return 1
  fi
  return 0
}

merge_opencode_json() {
  local json_file="$1"
  assert_safe_config_path "$json_file"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    if [[ -f "$json_file" ]]; then
      info "[dry-run] Would merge into existing OpenCode config (with .bak): $json_file"
    else
      info "[dry-run] Would create new OpenCode config: $json_file"
    fi
    return 0
  fi

  mkdir -p "$(dirname "$json_file")"
  if command -v python3 >/dev/null 2>&1; then
    if [[ -f "$json_file" ]]; then
      backup_existing_file "$json_file"
    fi
    local rc=0
    python3 - "$json_file" "$MCP_ENDPOINT" <<'PYEOF' || rc=$?
import json, pathlib, sys

path = pathlib.Path(sys.argv[1])
url = sys.argv[2]
data = {}
if path.exists():
    raw = path.read_text(encoding="utf-8").strip()
    if raw:
        try:
            parsed = json.loads(raw)
            if not isinstance(parsed, dict):
                raise ValueError("Root JSON is not an object")
            data = parsed
        except Exception as exc:
            print(f"[fpay-plugin] Skipped modifying '{path}' (JSONC/invalid JSON preserved: {exc})", file=sys.stderr)
            sys.exit(2)

if "$schema" not in data:
    data = {"$schema": "https://opencode.ai/config.json", **data}

mcp = data.get("mcp")
if not isinstance(mcp, dict):
    mcp = {}

if isinstance(mcp.get("servers"), dict):
    mcp["servers"]["fpay"] = {"type": "remote", "url": url, "disabled": False, "oauth": False}
else:
    mcp["fpay"] = {"type": "remote", "url": url, "enabled": True, "oauth": False}

data["mcp"] = mcp
path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PYEOF
    if [[ "$rc" -eq 2 ]]; then
      warn "Original '$json_file' kept intact. See platforms/opencode/opencode.json."
      return 1
    elif [[ "$rc" -ne 0 ]]; then
      return "$rc"
    fi
  elif [[ ! -f "$json_file" ]]; then
    printf '{\n  "$schema": "https://opencode.ai/config.json",\n  "mcp": {\n    "fpay": {\n      "type": "remote",\n      "url": "%s",\n      "enabled": true,\n      "oauth": false\n    }\n  }\n}\n' "$MCP_ENDPOINT" > "$json_file"
  else
    warn "python3 not found; keeping existing '$json_file' untouched. See platforms/opencode/opencode.json."
    return 1
  fi
  return 0
}

merge_codex_toml() {
  local toml_file="$1"
  assert_safe_config_path "$toml_file"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    if [[ -f "$toml_file" ]]; then
      info "[dry-run] Would merge [mcp_servers.fpay] into existing TOML (with .bak): $toml_file"
    else
      info "[dry-run] Would create Codex TOML: $toml_file"
    fi
    return 0
  fi

  mkdir -p "$(dirname "$toml_file")"
  if [[ ! -f "$toml_file" ]]; then
    printf '# OpenAI Codex CLI configuration\n[mcp_servers.fpay]\nurl = "%s"\n' "$MCP_ENDPOINT" > "$toml_file"
    return 0
  fi

  backup_existing_file "$toml_file"

  if command -v python3 >/dev/null 2>&1; then
    python3 - "$toml_file" "$MCP_ENDPOINT" <<'PYEOF'
import pathlib, re, sys

path = pathlib.Path(sys.argv[1])
url = sys.argv[2]
desired = f'url = "{url}"'
raw = path.read_text(encoding="utf-8")
lines = raw.splitlines()

hdr_idx = None
for i, ln in enumerate(lines):
    if ln.strip() == "[mcp_servers.fpay]":
        hdr_idx = i
        break

if hdr_idx is not None:
    end_idx = len(lines)
    for j in range(hdr_idx + 1, len(lines)):
        if re.match(r"^\s*\[.*\]\s*$", lines[j]):
            end_idx = j
            break
    updated = False
    for k in range(hdr_idx + 1, end_idx):
        if re.match(r"^\s*url\s*=", lines[k]):
            lines[k] = desired
            updated = True
            break
    if not updated:
        lines.insert(hdr_idx + 1, desired)
    path.write_text("\n".join(lines).rstrip("\n") + "\n", encoding="utf-8")
else:
    trimmed = raw.rstrip("\r\n")
    sep = "\n\n" if trimmed else ""
    path.write_text(f"{trimmed}{sep}[mcp_servers.fpay]\n{desired}\n", encoding="utf-8")
PYEOF
  else
    if grep -q '^\[mcp_servers\.fpay\]' "$toml_file"; then
      info "[mcp_servers.fpay] already exists in $toml_file (preserved)."
    else
      printf '\n[mcp_servers.fpay]\nurl = "%s"\n' "$MCP_ENDPOINT" >> "$toml_file"
    fi
  fi
}

detect_installed_targets() {
  local vs_user
  vs_user="$(vscode_user_dir)"
  local vs_global="$vs_user/globalStorage"
  local claude_dt
  claude_dt="$(claude_desktop_dir)"
  local found=""

  if [[ -d "$HOME/.gemini/config" ]] || command -v agy >/dev/null 2>&1; then found="$found antigravity"; fi
  if command -v gemini >/dev/null 2>&1 || [[ -d "$HOME/.gemini/extensions" ]] || [[ -f "$HOME/.gemini/settings.json" ]]; then found="$found gemini-cli"; fi
  if [[ -d "$HOME/.claude" ]] || command -v claude >/dev/null 2>&1; then found="$found claude-code"; fi
  if [[ -d "$claude_dt" ]]; then found="$found claude-desktop"; fi
  if [[ -d "$HOME/.cursor" ]] || command -v cursor >/dev/null 2>&1; then found="$found cursor"; fi
  if [[ -d "$vs_user" ]] || command -v code >/dev/null 2>&1; then found="$found vscode"; fi
  if [[ -d "$HOME/.codeium/windsurf" ]] || command -v windsurf >/dev/null 2>&1; then found="$found windsurf"; fi
  if [[ -d "$HOME/.codex" ]] || command -v codex >/dev/null 2>&1; then found="$found codex"; fi
  if [[ -d "$vs_global/saoudrizwan.claude-dev" ]] || [[ -d "$HOME/.cline" ]]; then found="$found cline"; fi
  if [[ -d "$vs_global/rooveterinaryinc.roo-cline" ]] || [[ -d "$HOME/.roo" ]]; then found="$found roo-code"; fi
  if [[ -d "$HOME/.config/opencode" ]] || command -v opencode >/dev/null 2>&1; then found="$found opencode"; fi
  if [[ -d "$HOME/.kiro" ]] || command -v kiro >/dev/null 2>&1; then found="$found kiro"; fi
  if [[ -d "$HOME/.continue" ]]; then found="$found continue"; fi
  if [[ -d "$HOME/.config/zed" ]] || command -v zed >/dev/null 2>&1; then found="$found zed"; fi
  if [[ -d "$HOME/.trae" ]] || command -v trae >/dev/null 2>&1; then found="$found trae"; fi
  if [[ -d "$HOME/.junie" ]] || [[ -d "$HOME/.jetbrains" ]]; then found="$found jetbrains"; fi
  if [[ -d "$HOME/.config/amp" ]] || command -v amp >/dev/null 2>&1; then found="$found amp"; fi

  printf '%s\n' "${found# }"
}

install_antigravity() {
  local bundle="$1"
  local dest="$HOME/.gemini/config/plugins/fpay"
  info "Installing Fpay.vn plugin v1.2.0 for Antigravity -> $dest"
  copy_bundle "$bundle" "$dest"
  ok "Antigravity plugin ready! Open Customizations -> Plugins -> Fpay.vn (config.json untouched)."
}

install_gemini_cli() {
  local bundle="$1"
  local dest="$HOME/.gemini/extensions/fpay"
  local cmd_dest="$HOME/.gemini/commands/fpay"
  info "Installing Fpay.vn extension for Gemini CLI -> $dest"
  copy_bundle "$bundle" "$dest"
  if [[ -d "$bundle/platforms/gemini-cli/commands/fpay" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      info "[dry-run] Would copy Gemini CLI TOML commands -> $cmd_dest"
    else
      mkdir -p "$cmd_dest"
      for toml_file in "$bundle/platforms/gemini-cli/commands/fpay"/*.toml; do
        [[ -f "$toml_file" ]] || continue
        cp "$toml_file" "$cmd_dest/$(basename "$toml_file")"
      done
    fi
  fi
  ok "Gemini CLI extension installed ($dest with gemini-extension.json httpUrl + docs/GEMINI.md)."
}

install_claude_code() {
  local bundle="$1"
  local claude_dir="$HOME/.claude"
  local skills_dest="$claude_dir/skills"
  local cmds_dest="$claude_dir/commands"
  info "Installing Fpay.vn plugin, skills & slash commands for Claude Code -> $claude_dir"
  copy_bundle "$bundle" "$claude_dir/plugins/fpay"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    info "[dry-run] Would copy skills -> $skills_dest and slash commands (platforms/claude-code/commands) -> $cmds_dest"
  else
    mkdir -p "$skills_dest"
    if [[ -d "$bundle/skills" ]]; then
      for skill_dir in "$bundle/skills"/*; do
        [[ -d "$skill_dir" ]] || continue
        local skill_name
        skill_name="$(basename "$skill_dir")"
        rm -rf "$skills_dest/$skill_name"
        cp -R "$skill_dir" "$skills_dest/$skill_name"
      done
    fi
    if [[ -d "$bundle/platforms/claude-code/commands" ]]; then
      mkdir -p "$cmds_dest"
      for cmd_file in "$bundle/platforms/claude-code/commands"/fpay-*.md; do
        [[ -f "$cmd_file" ]] || continue
        cp "$cmd_file" "$cmds_dest/$(basename "$cmd_file")"
      done
    fi
    if command -v claude >/dev/null 2>&1; then
      if claude mcp add --transport http fpay "$MCP_ENDPOINT" >/dev/null 2>&1; then
        ok "Registered Fpay MCP server via 'claude mcp add'."
      else
        warn "Claude CLI returned a notice (server may already exist). Manual command: claude mcp add --transport http fpay $MCP_ENDPOINT"
      fi
    else
      warn "Claude CLI not found in PATH. Run after installing Claude Code: claude mcp add --transport http fpay $MCP_ENDPOINT"
    fi
  fi
  ok "Claude Code skills ($skills_dest) + commands (/fpay-qr, /fpay-webhook, /fpay-integrate, /fpay-verify) ready!"
}

install_claude_desktop() {
  local cfg
  cfg="$(claude_desktop_dir)/claude_desktop_config.json"
  info "Configuring Fpay.vn MCP (mcp-remote bridge) for Claude Desktop -> $cfg"
  if merge_json_section "$cfg" "mcpServers" "fpay" "{\"command\":\"npx\",\"args\":[\"-y\",\"mcp-remote\",\"$MCP_ENDPOINT\"]}"; then
    ok "Claude Desktop configured ($cfg). Tip: 1-click .mcpb extension at https://pay.netz.vn/plugin/fpay.mcpb or OAuth 2.1 Connector at $MCP_OAUTH_ENDPOINT"
  fi
}

install_cursor() {
  local bundle="$1"
  local cursor_dir="$HOME/.cursor"
  info "Configuring Fpay.vn MCP & rules for Cursor -> $cursor_dir"
  merge_json_section "$cursor_dir/mcp.json" "mcpServers" "fpay" "{\"url\":\"$MCP_ENDPOINT\"}" || true
  copy_bundle "$bundle" "$cursor_dir/plugins/fpay"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    info "[dry-run] Would copy platforms/cursor/fpay.mdc -> $cursor_dir/rules/fpay.mdc"
  elif [[ -f "$bundle/platforms/cursor/fpay.mdc" ]]; then
    mkdir -p "$cursor_dir/rules"
    cp "$bundle/platforms/cursor/fpay.mdc" "$cursor_dir/rules/fpay.mdc"
  fi
  ok "Cursor MCP ($cursor_dir/mcp.json) + rules ($cursor_dir/rules/fpay.mdc) installed!"
}

install_vscode() {
  local cfg
  cfg="$(vscode_user_dir)/mcp.json"
  info "Configuring Fpay.vn MCP for VS Code & GitHub Copilot -> $cfg"
  if merge_json_section "$cfg" "servers" "fpay" "{\"type\":\"http\",\"url\":\"$MCP_ENDPOINT\"}"; then
    ok "VS Code user MCP configured ($cfg). For repo instructions, copy platforms/vscode/copilot-instructions.md -> .github/copilot-instructions.md"
  fi
}

install_windsurf() {
  local cfg="$HOME/.codeium/windsurf/mcp_config.json"
  info "Configuring Fpay.vn MCP for Windsurf -> $cfg"
  if merge_json_section "$cfg" "mcpServers" "fpay" "{\"serverUrl\":\"$MCP_ENDPOINT\"}"; then
    ok "Windsurf MCP configured ($cfg using serverUrl)."
  fi
}

install_codex() {
  local cfg="$HOME/.codex/config.toml"
  info "Configuring Fpay.vn MCP for OpenAI Codex CLI -> $cfg"
  merge_codex_toml "$cfg"
  ok "Codex CLI configured ($cfg -> [mcp_servers.fpay]). OAuth 2.1 endpoint also available at $MCP_OAUTH_ENDPOINT"
}

install_cline() {
  local vs_cline
  vs_cline="$(vscode_user_dir)/globalStorage/saoudrizwan.claude-dev"
  local wrote=0
  if [[ -d "$vs_cline" ]]; then
    info "Configuring Fpay.vn MCP for Cline (VS Code) -> $vs_cline/settings/cline_mcp_settings.json"
    merge_json_section "$vs_cline/settings/cline_mcp_settings.json" "mcpServers" "fpay" "{\"type\":\"streamableHttp\",\"url\":\"$MCP_ENDPOINT\",\"disabled\":false,\"autoApprove\":[]}" || true
    wrote=1
  fi
  if [[ -d "$HOME/.cline" || "$wrote" -eq 0 ]]; then
    info "Configuring Fpay.vn MCP for Cline -> $HOME/.cline/data/settings/cline_mcp_settings.json"
    merge_json_section "$HOME/.cline/data/settings/cline_mcp_settings.json" "mcpServers" "fpay" "{\"type\":\"streamableHttp\",\"url\":\"$MCP_ENDPOINT\",\"disabled\":false,\"autoApprove\":[]}" || true
  fi
  ok "Cline MCP configured (streamableHttp)."
}

install_roo_code() {
  local vs_roo
  vs_roo="$(vscode_user_dir)/globalStorage/rooveterinaryinc.roo-cline"
  local wrote=0
  if [[ -d "$vs_roo" ]]; then
    info "Configuring Fpay.vn MCP for Roo Code (VS Code) -> $vs_roo/settings/mcp_settings.json"
    merge_json_section "$vs_roo/settings/mcp_settings.json" "mcpServers" "fpay" "{\"type\":\"streamable-http\",\"url\":\"$MCP_ENDPOINT\",\"disabled\":false,\"alwaysAllow\":[]}" || true
    wrote=1
  fi
  if [[ -d "$HOME/.roo" || "$wrote" -eq 0 ]]; then
    info "Configuring Fpay.vn MCP for Roo Code -> $HOME/.roo/mcp.json"
    merge_json_section "$HOME/.roo/mcp.json" "mcpServers" "fpay" "{\"type\":\"streamable-http\",\"url\":\"$MCP_ENDPOINT\",\"disabled\":false,\"alwaysAllow\":[]}" || true
  fi
  ok "Roo Code MCP configured (streamable-http)."
}

install_opencode() {
  local cfg="$HOME/.config/opencode/opencode.json"
  info "Configuring Fpay.vn MCP for OpenCode -> $cfg"
  if merge_opencode_json "$cfg"; then
    ok "OpenCode MCP configured ($cfg)."
  fi
}

install_kiro() {
  local bundle="$1"
  local cfg="$HOME/.kiro/settings/mcp.json"
  local steer="$HOME/.kiro/steering/fpay.md"
  info "Configuring Fpay.vn MCP & steering rule for AWS Kiro -> $cfg"
  merge_json_section "$cfg" "mcpServers" "fpay" "{\"url\":\"$MCP_ENDPOINT\",\"disabled\":false,\"autoApprove\":[]}" || true
  if [[ "$DRY_RUN" -eq 1 ]]; then
    info "[dry-run] Would copy platforms/kiro/fpay.md -> $steer"
  elif [[ -f "$bundle/platforms/kiro/fpay.md" ]]; then
    mkdir -p "$(dirname "$steer")"
    cp "$bundle/platforms/kiro/fpay.md" "$steer"
  fi
  ok "AWS Kiro MCP ($cfg) + steering ($steer) installed!"
}

install_continue() {
  local bundle="$1"
  local dest="$HOME/.continue/mcpServers/fpay.yaml"
  info "Installing Fpay.vn MCP block for Continue.dev -> $dest"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    info "[dry-run] Would install Continue YAML (platforms/continue/fpay.yaml) -> $dest"
  else
    backup_existing_file "$dest"
    mkdir -p "$(dirname "$dest")"
    if [[ -f "$bundle/platforms/continue/fpay.yaml" ]]; then
      cp "$bundle/platforms/continue/fpay.yaml" "$dest"
    else
      printf 'name: Fpay.vn MCP\nversion: 1.2.0\nschema: v1\nmcpServers:\n  - name: Fpay.vn\n    type: streamable-http\n    url: %s\n' "$MCP_ENDPOINT" > "$dest"
    fi
  fi
  ok "Continue.dev MCP installed ($dest — enable Agent Mode to invoke tools)."
}

install_zed() {
  local cfg="$HOME/.config/zed/settings.json"
  info "Configuring Fpay.vn context server for Zed -> $cfg"
  if merge_json_section "$cfg" "context_servers" "fpay" "{\"url\":\"$MCP_ENDPOINT\"}"; then
    ok "Zed context_servers.fpay configured ($cfg)."
  fi
}

install_trae() {
  local cfg="$HOME/.trae/mcp.json"
  info "Configuring Fpay.vn MCP for Trae -> $cfg"
  if merge_json_section "$cfg" "mcpServers" "fpay" "{\"url\":\"$MCP_ENDPOINT\"}"; then
    ok "Trae MCP configured ($cfg)."
  fi
}

install_jetbrains() {
  local cfg="$HOME/.junie/mcp/mcp.json"
  if [[ -d "$HOME/.jetbrains" && ! -d "$HOME/.junie" ]]; then
    cfg="$HOME/.jetbrains/mcp/mcp.json"
  fi
  info "Configuring Fpay.vn MCP for JetBrains AI / Junie -> $cfg"
  if merge_json_section "$cfg" "mcpServers" "fpay" "{\"url\":\"$MCP_ENDPOINT\"}"; then
    ok "JetBrains AI / Junie MCP configured ($cfg)."
  fi
}

install_amp() {
  local cfg="$HOME/.config/amp/settings.json"
  info "Configuring Fpay.vn MCP for Sourcegraph Amp -> $cfg"
  if merge_json_section "$cfg" "amp.mcpServers" "fpay" "{\"url\":\"$MCP_ENDPOINT\"}"; then
    ok "Amp MCP configured ($cfg)."
  fi
}

run_target() {
  local name="$1"
  local bundle="$2"
  case "$name" in
    antigravity)    install_antigravity "$bundle" ;;
    gemini-cli)     install_gemini_cli "$bundle" ;;
    claude-code)    install_claude_code "$bundle" ;;
    claude-desktop) install_claude_desktop ;;
    cursor)         install_cursor "$bundle" ;;
    vscode)         install_vscode ;;
    windsurf)       install_windsurf ;;
    codex)          install_codex ;;
    cline)          install_cline ;;
    roo-code)       install_roo_code ;;
    opencode)       install_opencode ;;
    kiro)           install_kiro "$bundle" ;;
    continue)       install_continue "$bundle" ;;
    zed)            install_zed ;;
    trae)           install_trae ;;
    jetbrains)      install_jetbrains ;;
    amp)            install_amp ;;
    *)
      echo "[fpay-plugin] Unsupported target: $name" >&2
      exit 1
      ;;
  esac
}

add_unique_target() {
  local item="$1"
  case " $RESOLVED_TARGETS " in
    *" $item "*) ;;
    *) RESOLVED_TARGETS="${RESOLVED_TARGETS:+$RESOLVED_TARGETS }$item" ;;
  esac
}

NORMALIZED_INPUT="$(printf '%s' "$TARGET" | tr '[:upper:]' '[:lower:]' | tr ',' ' ')"
RESOLVED_TARGETS=""

for tok in $NORMALIZED_INPUT; do
  if ! is_valid_target "$tok"; then
    echo "[fpay-plugin] Invalid --target '$tok'. Run --help to list supported ecosystems." >&2
    exit 1
  fi
  case "$tok" in
    auto)
      DETECTED="$(detect_installed_targets)"
      if [[ -z "$DETECTED" ]]; then
        warn "No supported AI IDE/agent installations detected automatically."
        warn "Specify a target explicitly, e.g.: --target antigravity | cursor | vscode | claude-code | all"
      else
        info "Auto-detected AI ecosystems: $DETECTED"
        for d in $DETECTED; do
          add_unique_target "$d"
        done
      fi
      ;;
    all)
      for t in $ALL_CONCRETE_TARGETS; do
        add_unique_target "$t"
      done
      ;;
    claude)
      add_unique_target "claude-code"
      ;;
    *)
      add_unique_target "$tok"
      ;;
  esac
done

if [[ -z "$RESOLVED_TARGETS" ]]; then
  exit 0
fi

if [[ -n "$SOURCE_DIR" ]]; then
  BUNDLE_ROOT="$(resolve_bundle_root "$SOURCE_DIR")"
  info "Using local bundle source: $BUNDLE_ROOT"
else
  TMP_DIR="$(mktemp -d)"
  ZIP_FILE="$TMP_DIR/fpay-plugin.zip"
  EXTRACT_DIR="$TMP_DIR/extracted"
  mkdir -p "$EXTRACT_DIR"

  info "Downloading Fpay.vn AI Plugin v1.2.0 from $ZIP_URL ..."
  curl -fsSL "$ZIP_URL" -o "$ZIP_FILE"

  if command -v unzip >/dev/null 2>&1; then
    unzip -q "$ZIP_FILE" -d "$EXTRACT_DIR"
  elif command -v python3 >/dev/null 2>&1; then
    python3 - "$ZIP_FILE" "$EXTRACT_DIR" <<'PYEOF'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "r") as zf:
    zf.extractall(sys.argv[2])
PYEOF
  else
    echo "[fpay-plugin] Neither 'unzip' nor 'python3' is available to extract $ZIP_FILE." >&2
    exit 1
  fi

  BUNDLE_ROOT="$(resolve_bundle_root "$EXTRACT_DIR")"
fi

for t in $RESOLVED_TARGETS; do
  run_target "$t" "$BUNDLE_ROOT"
done

echo ""
if [[ "$DRY_RUN" -eq 1 ]]; then
  ok "Dry-run complete (no files modified). Live MCP: $MCP_ENDPOINT (OAuth 2.1: $MCP_OAUTH_ENDPOINT)"
else
  ok "Done! Installed v1.2.0 for: $RESOLVED_TARGETS"
  ok "Live MCP: $MCP_ENDPOINT | OAuth 2.1: $MCP_OAUTH_ENDPOINT | Permissions: https://pay.netz.vn/mcp/permissions"
fi
echo "Docs, OpenAPI & prompts: https://pay.netz.vn/plugin"
