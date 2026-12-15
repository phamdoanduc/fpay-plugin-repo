<#
.SYNOPSIS
  Official Fpay.vn Universal Multi-Ecosystem AI Plugin & MCP Installer for Windows (v1.2.0).
  Supports 17 AI IDEs, CLI Agents, and Desktop Clients with safe non-destructive config merge (.bak backup).
.DESCRIPTION
  Targets (-Target or $env:FPAY_PLUGIN_TARGET):
    antigravity (default), auto, all, gemini-cli, claude-code (alias: claude),
    claude-desktop, cursor, vscode, windsurf, codex, cline, roo-code,
    opencode, kiro, continue, zed, trae, jetbrains, amp.
  Multiple targets may also be comma-separated (e.g. -Target "antigravity,cursor,vscode").
.EXAMPLE
  irm https://pay.netz.vn/plugin/install.ps1 | iex
.EXAMPLE
  $env:FPAY_PLUGIN_TARGET='auto'; irm https://pay.netz.vn/plugin/install.ps1 | iex
.EXAMPLE
  .\install.ps1 -Target all
.EXAMPLE
  .\install.ps1 -Target auto -SourceDir .\plugin -DryRun
#>
param(
    [string]$Target = $(if ($env:FPAY_PLUGIN_TARGET) { $env:FPAY_PLUGIN_TARGET } else { "antigravity" }),

    [string]$ZipUrl = $(if ($env:FPAY_PLUGIN_ZIP_URL) { $env:FPAY_PLUGIN_ZIP_URL } else { "https://pay.netz.vn/plugin/fpay-plugin.zip" }),

    [string]$SourceDir = "",

    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$McpEndpoint = "https://pay.netz.vn/mcp"
$McpOAuthEndpoint = "https://pay.netz.vn/mcp/oauth"
$TempRoot = $null

$AllConcreteTargets = @(
    "antigravity",
    "gemini-cli",
    "claude-code",
    "claude-desktop",
    "cursor",
    "vscode",
    "windsurf",
    "codex",
    "cline",
    "roo-code",
    "opencode",
    "kiro",
    "continue",
    "zed",
    "trae",
    "jetbrains",
    "amp"
)

$ValidTargets = @("auto", "all", "claude") + $AllConcreteTargets

function Write-Info([string]$Msg) {
    Write-Host "[fpay-plugin] $Msg" -ForegroundColor Cyan
}

function Write-Ok([string]$Msg) {
    Write-Host "[fpay-plugin] $Msg" -ForegroundColor Green
}

function Write-Warn([string]$Msg) {
    Write-Host "[fpay-plugin] $Msg" -ForegroundColor Yellow
}

function Get-UserHome {
    if ($env:FPAY_HOME -and $env:FPAY_HOME.Trim().Length -gt 0) {
        return $env:FPAY_HOME
    }
    return $HOME
}

function Get-AppDataPath {
    if ($env:APPDATA -and $env:APPDATA.Trim().Length -gt 0) {
        return $env:APPDATA
    }
    return (Join-Path (Get-UserHome) "AppData\Roaming")
}

function Assert-SafeConfigPath([string]$Path) {
    $norm = ($Path -replace '/', '\').ToLowerInvariant()
    if ($norm -match '\\\.gemini\\config\\config\.json$') {
        throw "Safety guard: refusing to modify Antigravity config.json ($Path)."
    }
}

function Backup-ExistingFile([string]$FilePath) {
    if (-not (Test-Path $FilePath)) {
        return $null
    }
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $bakPath = "$FilePath.bak.$stamp"
    if ($DryRun) {
        Write-Info "[dry-run] Would back up $FilePath -> $bakPath"
        return $bakPath
    }
    Copy-Item -Path $FilePath -Destination $bakPath -Force
    Write-Info "Backup created: $bakPath"
    return $bakPath
}

function Write-Utf8NoBom([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Parent $FilePath
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($FilePath, $Content, (New-Object System.Text.UTF8Encoding($false)))
}

function Resolve-BundleRoot([string]$DirPath) {
    if (Test-Path (Join-Path $DirPath "plugin.json")) {
        return $DirPath
    }
    $nested = Join-Path $DirPath "fpay"
    if (Test-Path (Join-Path $nested "plugin.json")) {
        return $nested
    }
    $childMatch = Get-ChildItem -Path $DirPath -Directory -ErrorAction SilentlyContinue | Where-Object {
        Test-Path (Join-Path $_.FullName "plugin.json")
    } | Select-Object -First 1
    if ($childMatch) {
        return $childMatch.FullName
    }
    throw "Could not locate plugin.json inside '$DirPath'."
}

function Copy-PluginBundle([string]$FromDir, [string]$ToDir) {
    if ($DryRun) {
        Write-Info "[dry-run] Would copy plugin bundle '$FromDir' -> '$ToDir'"
        return
    }
    if (Test-Path $ToDir) {
        Remove-Item -Path $ToDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $ToDir -Force | Out-Null
    # Use -Force so dot-directories (.claude-plugin, .codex-plugin, .cursor-plugin) are always copied on PS 5.1; exclude dist/
    Get-ChildItem -Path $FromDir -Force | Where-Object { $_.Name -ne "dist" -and $_.Name -ne ".git" } | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $ToDir $_.Name) -Recurse -Force
    }
    if (-not (Test-Path (Join-Path $ToDir "plugin.json"))) {
        throw "Verification failed: plugin.json missing after install to '$ToDir'."
    }
}

function Convert-PsObjectToOrdered($Obj) {
    $out = [ordered]@{}
    if ($null -eq $Obj) {
        return $out
    }
    if ($Obj -is [System.Collections.IDictionary]) {
        foreach ($k in $Obj.Keys) {
            $out[$k] = $Obj[$k]
        }
        return $out
    }
    foreach ($prop in $Obj.PSObject.Properties) {
        $out[$prop.Name] = $prop.Value
    }
    return $out
}

function Merge-JsonSectionServer(
    [string]$JsonPath,
    [string]$SectionKey,
    [string]$ServerName,
    [System.Collections.IDictionary]$ServerConfig,
    [string]$SchemaUrl = ""
) {
    Assert-SafeConfigPath -Path $JsonPath

    if ($DryRun) {
        $mode = if (Test-Path $JsonPath) { "merge into existing (with .bak)" } else { "create new" }
        Write-Info "[dry-run] Would $mode JSON '$JsonPath' ($SectionKey.$ServerName)"
        return $true
    }

    $parent = Split-Path -Parent $JsonPath
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    $data = [ordered]@{}
    if (Test-Path $JsonPath) {
        $raw = Get-Content -Path $JsonPath -Raw -Encoding UTF8
        if ($raw -and $raw.Trim().Length -gt 0) {
            try {
                $parsed = $raw | ConvertFrom-Json
                if ($null -eq $parsed -or ($parsed -is [System.Array])) {
                    throw "Root JSON is not an object."
                }
                $data = Convert-PsObjectToOrdered $parsed
            } catch {
                Write-Warn "Skipped modifying '$JsonPath' (contains comments/JSONC or invalid JSON; original preserved untouched)."
                Write-Warn "Add under `"$SectionKey`": `"$ServerName`": $($ServerConfig | ConvertTo-Json -Compress -Depth 6)"
                return $false
            }
        }
        Backup-ExistingFile -FilePath $JsonPath | Out-Null
    }

    if ($SchemaUrl -and -not $data.Contains('$schema')) {
        $newData = [ordered]@{ '$schema' = $SchemaUrl }
        foreach ($k in $data.Keys) {
            $newData[$k] = $data[$k]
        }
        $data = $newData
    }

    $section = [ordered]@{}
    if ($data.Contains($SectionKey) -and $null -ne $data[$SectionKey]) {
        $section = Convert-PsObjectToOrdered $data[$SectionKey]
    }
    $section[$ServerName] = $ServerConfig
    $data[$SectionKey] = $section

    $jsonText = $data | ConvertTo-Json -Depth 12
    Write-Utf8NoBom -FilePath $JsonPath -Content ($jsonText + "`n")
    return $true
}

function Merge-OpenCodeConfig([string]$JsonPath) {
    Assert-SafeConfigPath -Path $JsonPath

    if ($DryRun) {
        $mode = if (Test-Path $JsonPath) { "merge into existing (with .bak)" } else { "create new" }
        Write-Info "[dry-run] Would $mode OpenCode config '$JsonPath'"
        return $true
    }

    $parent = Split-Path -Parent $JsonPath
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    $data = [ordered]@{}
    if (Test-Path $JsonPath) {
        $raw = Get-Content -Path $JsonPath -Raw -Encoding UTF8
        if ($raw -and $raw.Trim().Length -gt 0) {
            try {
                $parsed = $raw | ConvertFrom-Json
                if ($null -eq $parsed -or ($parsed -is [System.Array])) {
                    throw "Root JSON is not an object."
                }
                $data = Convert-PsObjectToOrdered $parsed
            } catch {
                Write-Warn "Skipped modifying '$JsonPath' (invalid JSON/JSONC; original preserved). See platforms/opencode/opencode.json."
                return $false
            }
        }
        Backup-ExistingFile -FilePath $JsonPath | Out-Null
    }

    if (-not $data.Contains('$schema')) {
        $newData = [ordered]@{ '$schema' = "https://opencode.ai/config.json" }
        foreach ($k in $data.Keys) { $newData[$k] = $data[$k] }
        $data = $newData
    }

    $mcpSection = [ordered]@{}
    if ($data.Contains("mcp") -and $null -ne $data["mcp"]) {
        $mcpSection = Convert-PsObjectToOrdered $data["mcp"]
    }

    if ($mcpSection.Contains("servers") -and $null -ne $mcpSection["servers"]) {
        # OpenCode v2 schema (mcp.servers.<name>, omits 'enabled', uses optional 'disabled')
        $servers = Convert-PsObjectToOrdered $mcpSection["servers"]
        $servers["fpay"] = [ordered]@{
            type     = "remote"
            url      = $McpEndpoint
            disabled = $false
            oauth    = $false
        }
        $mcpSection["servers"] = $servers
    } else {
        # OpenCode v1/compat schema (mcp.<name>)
        $mcpSection["fpay"] = [ordered]@{
            type    = "remote"
            url     = $McpEndpoint
            enabled = $true
            oauth   = $false
        }
    }

    $data["mcp"] = $mcpSection
    $jsonText = $data | ConvertTo-Json -Depth 12
    Write-Utf8NoBom -FilePath $JsonPath -Content ($jsonText + "`n")
    return $true
}

function Merge-CodexToml([string]$TomlPath) {
    Assert-SafeConfigPath -Path $TomlPath

    if ($DryRun) {
        $mode = if (Test-Path $TomlPath) { "merge into existing (with .bak)" } else { "create new" }
        Write-Info "[dry-run] Would $mode Codex TOML '$TomlPath' ([mcp_servers.fpay])"
        return
    }

    $parent = Split-Path -Parent $TomlPath
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    $desiredUrlLine = "url = `"$McpEndpoint`""
    if (-not (Test-Path $TomlPath)) {
        $fresh = "# OpenAI Codex CLI configuration`n[mcp_servers.fpay]`n$desiredUrlLine`n"
        Write-Utf8NoBom -FilePath $TomlPath -Content $fresh
        return
    }

    Backup-ExistingFile -FilePath $TomlPath | Out-Null
    $raw = Get-Content -Path $TomlPath -Raw -Encoding UTF8
    if ($null -eq $raw) { $raw = "" }
    $lines = [System.Collections.Generic.List[string]]::new()
    foreach ($ln in ($raw -split "`r?`n")) {
        $lines.Add($ln)
    }

    $headerIdx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim() -eq "[mcp_servers.fpay]") {
            $headerIdx = $i
            break
        }
    }

    if ($headerIdx -ge 0) {
        $endIdx = $lines.Count
        for ($j = $headerIdx + 1; $j -lt $lines.Count; $j++) {
            if ($lines[$j].Trim() -match '^\[.*\]$') {
                $endIdx = $j
                break
            }
        }
        $urlUpdated = $false
        for ($k = $headerIdx + 1; $k -lt $endIdx; $k++) {
            if ($lines[$k] -match '^\s*url\s*=') {
                $lines[$k] = $desiredUrlLine
                $urlUpdated = $true
                break
            }
        }
        if (-not $urlUpdated) {
            $lines.Insert($headerIdx + 1, $desiredUrlLine)
        }
        $updated = ($lines -join "`n").TrimEnd("`n") + "`n"
        Write-Utf8NoBom -FilePath $TomlPath -Content $updated
    } else {
        $trimmed = $raw.TrimEnd("`r", "`n")
        $sep = if ($trimmed.Length -gt 0) { "`n`n" } else { "" }
        $updated = "$trimmed$sep[mcp_servers.fpay]`n$desiredUrlLine`n"
        Write-Utf8NoBom -FilePath $TomlPath -Content $updated
    }
}

function Detect-InstalledTargets {
    $userHome = Get-UserHome
    $appData = Get-AppDataPath
    $vsGlobal = Join-Path $appData "Code\User\globalStorage"
    $detected = @()

    if ((Test-Path (Join-Path $userHome ".gemini\config")) -or (Get-Command agy -ErrorAction SilentlyContinue)) {
        $detected += "antigravity"
    }
    if ((Get-Command gemini -ErrorAction SilentlyContinue) -or (Test-Path (Join-Path $userHome ".gemini\extensions")) -or (Test-Path (Join-Path $userHome ".gemini\settings.json"))) {
        $detected += "gemini-cli"
    }
    if ((Test-Path (Join-Path $userHome ".claude")) -or (Get-Command claude -ErrorAction SilentlyContinue)) {
        $detected += "claude-code"
    }
    if (Test-Path (Join-Path $appData "Claude")) {
        $detected += "claude-desktop"
    }
    if ((Test-Path (Join-Path $userHome ".cursor")) -or (Get-Command cursor -ErrorAction SilentlyContinue)) {
        $detected += "cursor"
    }
    if ((Test-Path (Join-Path $appData "Code\User")) -or (Get-Command code -ErrorAction SilentlyContinue)) {
        $detected += "vscode"
    }
    if ((Test-Path (Join-Path $userHome ".codeium\windsurf")) -or (Get-Command windsurf -ErrorAction SilentlyContinue)) {
        $detected += "windsurf"
    }
    if ((Test-Path (Join-Path $userHome ".codex")) -or (Get-Command codex -ErrorAction SilentlyContinue)) {
        $detected += "codex"
    }
    if ((Test-Path (Join-Path $vsGlobal "saoudrizwan.claude-dev")) -or (Test-Path (Join-Path $userHome ".cline"))) {
        $detected += "cline"
    }
    if ((Test-Path (Join-Path $vsGlobal "rooveterinaryinc.roo-cline")) -or (Test-Path (Join-Path $userHome ".roo"))) {
        $detected += "roo-code"
    }
    if ((Test-Path (Join-Path $userHome ".config\opencode")) -or (Get-Command opencode -ErrorAction SilentlyContinue)) {
        $detected += "opencode"
    }
    if ((Test-Path (Join-Path $userHome ".kiro")) -or (Get-Command kiro -ErrorAction SilentlyContinue)) {
        $detected += "kiro"
    }
    if (Test-Path (Join-Path $userHome ".continue")) {
        $detected += "continue"
    }
    if ((Test-Path (Join-Path $appData "Zed")) -or (Get-Command zed -ErrorAction SilentlyContinue)) {
        $detected += "zed"
    }
    if ((Test-Path (Join-Path $userHome ".trae")) -or (Get-Command trae -ErrorAction SilentlyContinue)) {
        $detected += "trae"
    }
    if ((Test-Path (Join-Path $userHome ".junie")) -or (Test-Path (Join-Path $userHome ".jetbrains"))) {
        $detected += "jetbrains"
    }
    if ((Test-Path (Join-Path $userHome ".config\amp")) -or (Get-Command amp -ErrorAction SilentlyContinue)) {
        $detected += "amp"
    }

    return ,$detected
}

function Install-Antigravity([string]$BundleRoot) {
    $dest = Join-Path (Get-UserHome) ".gemini\config\plugins\fpay"
    Write-Info "Installing Fpay.vn plugin v1.2.0 for Antigravity -> $dest"
    Copy-PluginBundle -FromDir $BundleRoot -ToDir $dest
    Write-Ok "Antigravity plugin ready! Open Customizations -> Plugins -> Fpay.vn (config.json untouched)."
}

function Install-GeminiCli([string]$BundleRoot) {
    $extDir = Join-Path (Get-UserHome) ".gemini\extensions\fpay"
    $cmdDest = Join-Path (Get-UserHome) ".gemini\commands\fpay"
    Write-Info "Installing Fpay.vn extension for Gemini CLI -> $extDir"
    Copy-PluginBundle -FromDir $BundleRoot -ToDir $extDir
    $srcCmds = Join-Path $BundleRoot "platforms\gemini-cli\commands\fpay"
    if (Test-Path $srcCmds) {
        if ($DryRun) {
            Write-Info "[dry-run] Would copy Gemini CLI TOML commands -> $cmdDest"
        } else {
            New-Item -ItemType Directory -Path $cmdDest -Force | Out-Null
            Get-ChildItem -Path $srcCmds -Filter "*.toml" -File | ForEach-Object {
                Copy-Item -Path $_.FullName -Destination (Join-Path $cmdDest $_.Name) -Force
            }
        }
    }
    Write-Ok "Gemini CLI extension installed ($extDir with gemini-extension.json httpUrl + docs/GEMINI.md)."
}

function Install-ClaudeCode([string]$BundleRoot) {
    $claudeDir = Join-Path (Get-UserHome) ".claude"
    $skillsDest = Join-Path $claudeDir "skills"
    $cmdsDest = Join-Path $claudeDir "commands"
    $pluginDir = Join-Path $claudeDir "plugins\fpay"

    Write-Info "Installing Fpay.vn plugin, skills & slash commands for Claude Code -> $claudeDir"
    Copy-PluginBundle -FromDir $BundleRoot -ToDir $pluginDir

    if ($DryRun) {
        Write-Info "[dry-run] Would copy skills -> $skillsDest and slash commands (platforms\claude-code\commands) -> $cmdsDest"
    } else {
        New-Item -ItemType Directory -Path $skillsDest -Force | Out-Null
        $srcSkills = Join-Path $BundleRoot "skills"
        if (Test-Path $srcSkills) {
            Get-ChildItem -Path $srcSkills -Directory | ForEach-Object {
                $skillTarget = Join-Path $skillsDest $_.Name
                if (Test-Path $skillTarget) {
                    Remove-Item -Path $skillTarget -Recurse -Force
                }
                Copy-Item -Path $_.FullName -Destination $skillTarget -Recurse -Force
            }
        }

        $srcCmds = Join-Path $BundleRoot "platforms\claude-code\commands"
        if (Test-Path $srcCmds) {
            New-Item -ItemType Directory -Path $cmdsDest -Force | Out-Null
            Get-ChildItem -Path $srcCmds -Filter "fpay-*.md" -File | ForEach-Object {
                Copy-Item -Path $_.FullName -Destination (Join-Path $cmdsDest $_.Name) -Force
            }
        }

        $claudeCmd = Get-Command claude -ErrorAction SilentlyContinue
        if ($claudeCmd -and -not $env:FPAY_HOME) {
            try {
                & claude mcp add --transport http fpay $McpEndpoint | Out-Null
                Write-Ok "Registered Fpay MCP server via 'claude mcp add'."
            } catch {
                Write-Warn "Claude CLI returned a notice (server may already exist). Manual command: claude mcp add --transport http fpay $McpEndpoint"
            }
        } elseif (-not $claudeCmd) {
            Write-Warn "Claude CLI not found in PATH. Run after installing Claude Code: claude mcp add --transport http fpay $McpEndpoint"
        }
    }
    Write-Ok "Claude Code skills ($skillsDest) + commands (/fpay-qr, /fpay-webhook, /fpay-integrate, /fpay-verify) ready!"
}

function Install-ClaudeDesktop([string]$BundleRoot) {
    $cfgPath = Join-Path (Get-AppDataPath) "Claude\claude_desktop_config.json"
    Write-Info "Configuring Fpay.vn MCP (mcp-remote bridge) for Claude Desktop -> $cfgPath"
    $ok = Merge-JsonSectionServer -JsonPath $cfgPath -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
        command = "npx"
        args    = @("-y", "mcp-remote", $McpEndpoint)
    })
    if ($ok) {
        Write-Ok "Claude Desktop configured ($cfgPath). Tip: 1-click .mcpb extension at https://pay.netz.vn/plugin/fpay.mcpb or OAuth 2.1 Connector at $McpOAuthEndpoint"
    }
}

function Install-Cursor([string]$BundleRoot) {
    $cursorDir = Join-Path (Get-UserHome) ".cursor"
    $mcpFile = Join-Path $cursorDir "mcp.json"
    $pluginDir = Join-Path $cursorDir "plugins\fpay"
    $rulesDir = Join-Path $cursorDir "rules"
    $srcRule = Join-Path $BundleRoot "platforms\cursor\fpay.mdc"

    Write-Info "Configuring Fpay.vn MCP & rules for Cursor -> $cursorDir"
    Merge-JsonSectionServer -JsonPath $mcpFile -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
        url = $McpEndpoint
    }) | Out-Null
    Copy-PluginBundle -FromDir $BundleRoot -ToDir $pluginDir
    if ($DryRun) {
        Write-Info "[dry-run] Would copy platforms\cursor\fpay.mdc -> $rulesDir\fpay.mdc"
    } elseif (Test-Path $srcRule) {
        New-Item -ItemType Directory -Path $rulesDir -Force | Out-Null
        Copy-Item -Path $srcRule -Destination (Join-Path $rulesDir "fpay.mdc") -Force
    }
    Write-Ok "Cursor MCP ($mcpFile) + rules ($rulesDir\fpay.mdc) installed!"
}

function Install-VsCode([string]$BundleRoot) {
    $mcpFile = Join-Path (Get-AppDataPath) "Code\User\mcp.json"
    Write-Info "Configuring Fpay.vn MCP for VS Code & GitHub Copilot -> $mcpFile"
    $ok = Merge-JsonSectionServer -JsonPath $mcpFile -SectionKey "servers" -ServerName "fpay" -ServerConfig ([ordered]@{
        type = "http"
        url  = $McpEndpoint
    })
    if ($ok) {
        Write-Ok "VS Code user MCP configured ($mcpFile). For repo instructions, copy platforms/vscode/copilot-instructions.md -> .github/copilot-instructions.md"
    }
}

function Install-Windsurf([string]$BundleRoot) {
    $mcpFile = Join-Path (Get-UserHome) ".codeium\windsurf\mcp_config.json"
    Write-Info "Configuring Fpay.vn MCP for Windsurf -> $mcpFile"
    $ok = Merge-JsonSectionServer -JsonPath $mcpFile -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
        serverUrl = $McpEndpoint
    })
    if ($ok) {
        Write-Ok "Windsurf MCP configured ($mcpFile using serverUrl)."
    }
}

function Install-Codex([string]$BundleRoot) {
    $tomlFile = Join-Path (Get-UserHome) ".codex\config.toml"
    Write-Info "Configuring Fpay.vn MCP for OpenAI Codex CLI -> $tomlFile"
    Merge-CodexToml -TomlPath $tomlFile
    Write-Ok "Codex CLI configured ($tomlFile -> [mcp_servers.fpay]). OAuth 2.1 endpoint also available at $McpOAuthEndpoint"
}

function Install-Cline([string]$BundleRoot) {
    $vsClineDir = Join-Path (Get-AppDataPath) "Code\User\globalStorage\saoudrizwan.claude-dev"
    $homeClineDir = Join-Path (Get-UserHome) ".cline"
    $targets = @()
    if (Test-Path $vsClineDir) {
        $targets += (Join-Path $vsClineDir "settings\cline_mcp_settings.json")
    }
    if ((Test-Path $homeClineDir) -or $targets.Count -eq 0) {
        $targets += (Join-Path $homeClineDir "data\settings\cline_mcp_settings.json")
    }
    foreach ($cfg in $targets) {
        Write-Info "Configuring Fpay.vn MCP for Cline -> $cfg"
        Merge-JsonSectionServer -JsonPath $cfg -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
            type        = "streamableHttp"
            url         = $McpEndpoint
            disabled    = $false
            autoApprove = @()
        }) | Out-Null
    }
    Write-Ok "Cline MCP configured (streamableHttp)."
}

function Install-RooCode([string]$BundleRoot) {
    $vsRooDir = Join-Path (Get-AppDataPath) "Code\User\globalStorage\rooveterinaryinc.roo-cline"
    $homeRooDir = Join-Path (Get-UserHome) ".roo"
    $targets = @()
    if (Test-Path $vsRooDir) {
        $targets += (Join-Path $vsRooDir "settings\mcp_settings.json")
    }
    if ((Test-Path $homeRooDir) -or $targets.Count -eq 0) {
        $targets += (Join-Path $homeRooDir "mcp.json")
    }
    foreach ($cfg in $targets) {
        Write-Info "Configuring Fpay.vn MCP for Roo Code -> $cfg"
        Merge-JsonSectionServer -JsonPath $cfg -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
            type        = "streamable-http"
            url         = $McpEndpoint
            disabled    = $false
            alwaysAllow = @()
        }) | Out-Null
    }
    Write-Ok "Roo Code MCP configured (streamable-http)."
}

function Install-OpenCode([string]$BundleRoot) {
    $cfgPath = Join-Path (Get-UserHome) ".config\opencode\opencode.json"
    Write-Info "Configuring Fpay.vn MCP for OpenCode -> $cfgPath"
    $ok = Merge-OpenCodeConfig -JsonPath $cfgPath
    if ($ok) {
        Write-Ok "OpenCode MCP configured ($cfgPath)."
    }
}

function Install-Kiro([string]$BundleRoot) {
    $mcpFile = Join-Path (Get-UserHome) ".kiro\settings\mcp.json"
    $steerFile = Join-Path (Get-UserHome) ".kiro\steering\fpay.md"
    Write-Info "Configuring Fpay.vn MCP & steering rule for AWS Kiro -> $mcpFile"
    Merge-JsonSectionServer -JsonPath $mcpFile -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
        url         = $McpEndpoint
        disabled    = $false
        autoApprove = @()
    }) | Out-Null
    if ($DryRun) {
        Write-Info "[dry-run] Would copy platforms\kiro\fpay.md -> $steerFile"
    } else {
        $srcSteer = Join-Path $BundleRoot "platforms\kiro\fpay.md"
        if (Test-Path $srcSteer) {
            New-Item -ItemType Directory -Path (Split-Path -Parent $steerFile) -Force | Out-Null
            Copy-Item -Path $srcSteer -Destination $steerFile -Force
        }
    }
    Write-Ok "AWS Kiro MCP ($mcpFile) + steering ($steerFile) installed!"
}

function Install-Continue([string]$BundleRoot) {
    $yamlDest = Join-Path (Get-UserHome) ".continue\mcpServers\fpay.yaml"
    Write-Info "Installing Fpay.vn MCP block for Continue.dev -> $yamlDest"
    if ($DryRun) {
        Write-Info "[dry-run] Would install Continue YAML (platforms\continue\fpay.yaml) -> $yamlDest"
    } else {
        if (Test-Path $yamlDest) {
            Backup-ExistingFile -FilePath $yamlDest | Out-Null
        }
        New-Item -ItemType Directory -Path (Split-Path -Parent $yamlDest) -Force | Out-Null
        $srcYaml = Join-Path $BundleRoot "platforms\continue\fpay.yaml"
        if (Test-Path $srcYaml) {
            Copy-Item -Path $srcYaml -Destination $yamlDest -Force
        } else {
            $yamlContent = "name: Fpay.vn MCP`nversion: 1.2.0`nschema: v1`nmcpServers:`n  - name: Fpay.vn`n    type: streamable-http`n    url: $McpEndpoint`n"
            Write-Utf8NoBom -FilePath $yamlDest -Content $yamlContent
        }
    }
    Write-Ok "Continue.dev MCP installed ($yamlDest — enable Agent Mode to invoke tools)."
}

function Install-Zed([string]$BundleRoot) {
    $cfgPath = Join-Path (Get-AppDataPath) "Zed\settings.json"
    Write-Info "Configuring Fpay.vn context server for Zed -> $cfgPath"
    $ok = Merge-JsonSectionServer -JsonPath $cfgPath -SectionKey "context_servers" -ServerName "fpay" -ServerConfig ([ordered]@{
        url = $McpEndpoint
    })
    if ($ok) {
        Write-Ok "Zed context_servers.fpay configured ($cfgPath)."
    }
}

function Install-Trae([string]$BundleRoot) {
    $cfgPath = Join-Path (Get-UserHome) ".trae\mcp.json"
    Write-Info "Configuring Fpay.vn MCP for Trae -> $cfgPath"
    $ok = Merge-JsonSectionServer -JsonPath $cfgPath -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
        url = $McpEndpoint
    })
    if ($ok) {
        Write-Ok "Trae MCP configured ($cfgPath)."
    }
}

function Install-JetBrains([string]$BundleRoot) {
    $junieDir = Join-Path (Get-UserHome) ".junie"
    $jbDir = Join-Path (Get-UserHome) ".jetbrains"
    $cfgPath = if ((Test-Path $jbDir) -and -not (Test-Path $junieDir)) {
        Join-Path $jbDir "mcp\mcp.json"
    } else {
        Join-Path $junieDir "mcp\mcp.json"
    }
    Write-Info "Configuring Fpay.vn MCP for JetBrains AI / Junie -> $cfgPath"
    $ok = Merge-JsonSectionServer -JsonPath $cfgPath -SectionKey "mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
        url = $McpEndpoint
    })
    if ($ok) {
        Write-Ok "JetBrains AI / Junie MCP configured ($cfgPath)."
    }
}

function Install-Amp([string]$BundleRoot) {
    $cfgPath = Join-Path (Get-UserHome) ".config\amp\settings.json"
    Write-Info "Configuring Fpay.vn MCP for Sourcegraph Amp -> $cfgPath"
    $ok = Merge-JsonSectionServer -JsonPath $cfgPath -SectionKey "amp.mcpServers" -ServerName "fpay" -ServerConfig ([ordered]@{
        url = $McpEndpoint
    })
    if ($ok) {
        Write-Ok "Amp MCP configured ($cfgPath)."
    }
}

function Invoke-TargetInstall([string]$Name, [string]$BundleRoot) {
    switch ($Name) {
        "antigravity"    { Install-Antigravity -BundleRoot $BundleRoot }
        "gemini-cli"     { Install-GeminiCli -BundleRoot $BundleRoot }
        "claude-code"    { Install-ClaudeCode -BundleRoot $BundleRoot }
        "claude-desktop" { Install-ClaudeDesktop -BundleRoot $BundleRoot }
        "cursor"         { Install-Cursor -BundleRoot $BundleRoot }
        "vscode"         { Install-VsCode -BundleRoot $BundleRoot }
        "windsurf"       { Install-Windsurf -BundleRoot $BundleRoot }
        "codex"          { Install-Codex -BundleRoot $BundleRoot }
        "cline"          { Install-Cline -BundleRoot $BundleRoot }
        "roo-code"       { Install-RooCode -BundleRoot $BundleRoot }
        "opencode"       { Install-OpenCode -BundleRoot $BundleRoot }
        "kiro"           { Install-Kiro -BundleRoot $BundleRoot }
        "continue"       { Install-Continue -BundleRoot $BundleRoot }
        "zed"            { Install-Zed -BundleRoot $BundleRoot }
        "trae"           { Install-Trae -BundleRoot $BundleRoot }
        "jetbrains"      { Install-JetBrains -BundleRoot $BundleRoot }
        "amp"            { Install-Amp -BundleRoot $BundleRoot }
        default          { throw "Unsupported target: $Name" }
    }
}

try {
    $rawTokens = ($Target -split ",") | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_.Length -gt 0 }
    if ($rawTokens.Count -eq 0) {
        $rawTokens = @("antigravity")
    }

    foreach ($tok in $rawTokens) {
        if ($ValidTargets -notcontains $tok) {
            throw "Invalid -Target '$tok'. Supported: $($ValidTargets -join ', ')"
        }
    }

    $resolvedTargets = [System.Collections.Generic.List[string]]::new()
    foreach ($tok in $rawTokens) {
        if ($tok -eq "auto") {
            $detected = Detect-InstalledTargets
            if ($detected.Count -eq 0) {
                Write-Warn "No supported AI IDE/agent installations detected automatically."
                Write-Warn "Specify a target explicitly, e.g.: -Target antigravity | cursor | vscode | claude-code | all"
            } else {
                Write-Info "Auto-detected AI ecosystems: $($detected -join ', ')"
                foreach ($d in $detected) {
                    if (-not $resolvedTargets.Contains($d)) { $resolvedTargets.Add($d) }
                }
            }
        } elseif ($tok -eq "all") {
            foreach ($t in $AllConcreteTargets) {
                if (-not $resolvedTargets.Contains($t)) { $resolvedTargets.Add($t) }
            }
        } elseif ($tok -eq "claude") {
            if (-not $resolvedTargets.Contains("claude-code")) { $resolvedTargets.Add("claude-code") }
        } else {
            if (-not $resolvedTargets.Contains($tok)) { $resolvedTargets.Add($tok) }
        }
    }

    if ($resolvedTargets.Count -eq 0) {
        exit 0
    }

    $resolvedSource = ""
    if ($SourceDir -and $SourceDir.Trim().Length -gt 0) {
        $resolvedSource = Resolve-BundleRoot -DirPath (Resolve-Path $SourceDir).Path
        Write-Info "Using local bundle source: $resolvedSource"
    } else {
        $TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("fpay-plugin-" + [System.Guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null
        $zipFile = Join-Path $TempRoot "fpay-plugin.zip"
        $extractDir = Join-Path $TempRoot "extracted"

        Write-Info "Downloading Fpay.vn AI Plugin v1.2.0 from $ZipUrl ..."
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $ZipUrl -OutFile $zipFile -UseBasicParsing
        Expand-Archive -Path $zipFile -DestinationPath $extractDir -Force
        $resolvedSource = Resolve-BundleRoot -DirPath $extractDir
    }

    foreach ($t in $resolvedTargets) {
        Invoke-TargetInstall -Name $t -BundleRoot $resolvedSource
    }

    Write-Host ""
    if ($DryRun) {
        Write-Ok "Dry-run complete (no files modified). Live MCP: $McpEndpoint (OAuth 2.1: $McpOAuthEndpoint)"
    } else {
        Write-Ok "Done! Installed v1.2.0 for: $($resolvedTargets -join ', ')"
        Write-Ok "Live MCP: $McpEndpoint | OAuth 2.1: $McpOAuthEndpoint | Permissions: https://pay.netz.vn/mcp/permissions"
    }
    Write-Host "Docs, OpenAPI & prompts: https://pay.netz.vn/plugin" -ForegroundColor Gray
}
finally {
    if ($TempRoot -and (Test-Path $TempRoot)) {
        Remove-Item -Path $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
