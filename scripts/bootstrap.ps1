#requires -Version 5.1
<#
.SYNOPSIS
  Cài agent-toolbox vào một project. An toàn: backup trước khi merge, không overwrite bừa.
.EXAMPLE
  .\bootstrap.ps1 -Preset java-spring -ProjectPath .
#>
param(
  [string]$Preset = "",
  [string]$ProjectPath = "."
)
$ErrorActionPreference = "Stop"

# --- Resolve paths ---------------------------------------------------------
$ScriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$ToolboxRoot = Split-Path -Parent $ScriptDir
$Project     = (Resolve-Path $ProjectPath).Path

if ($Project -eq $ToolboxRoot) {
  Write-Error "ProjectPath trùng với toolbox. Mở project thật rồi chạy lại."
  exit 1
}

Write-Host "Toolbox : $ToolboxRoot" -ForegroundColor DarkGray
Write-Host "Project : $Project"     -ForegroundColor DarkGray

# --- Detect preset nếu chưa chỉ định --------------------------------------
function Detect-Preset {
  if ((Test-Path (Join-Path $Project "pom.xml")) -or (Test-Path (Join-Path $Project "build.gradle"))) {
    if (Test-Path (Join-Path $Project "src/main/java")) { return "java-spring" }
    return "java-spring"
  }
  if (Test-Path (Join-Path $Project "package.json")) { return "node" }
  return "generic"
}

if ([string]::IsNullOrWhiteSpace($Preset)) {
  $Preset = Detect-Preset
  Write-Host "Auto-detected preset: $Preset" -ForegroundColor Yellow
} else {
  Write-Host "Using preset: $Preset" -ForegroundColor Yellow
}

$PresetFile = Join-Path $ToolboxRoot "tools/presets/$Preset.yml"
if (-not (Test-Path $PresetFile)) {
  Write-Error "Preset '$Preset' không tồn tại ($PresetFile)."
  exit 1
}

# --- Tạo .agent/ -----------------------------------------------------------
$AgentDir   = Join-Path $Project ".agent"
$AgentScr   = Join-Path $AgentDir "scripts"
$AgentCtx   = Join-Path $AgentDir "context"
New-Item -ItemType Directory -Force $AgentDir, $AgentScr, $AgentCtx | Out-Null

# --- Copy tools / policy / preset -----------------------------------------
Copy-Item (Join-Path $ToolboxRoot "tools/tools.yml")  (Join-Path $AgentDir "tools.yml")  -Force
Copy-Item (Join-Path $ToolboxRoot "tools/policy.yml") (Join-Path $AgentDir "policy.yml") -Force
Copy-Item $PresetFile (Join-Path $AgentDir "preset.yml") -Force
Write-Host "Copied tools.yml, policy.yml, preset.yml (-> $Preset)" -ForegroundColor Green

# --- Copy runtime scripts (không copy bootstrap) --------------------------
$runtimeScripts = @("doctor.ps1","pack-context.ps1","agent-check.ps1","review-diff.ps1","safe-git.ps1","guard-bash.ps1")
foreach ($s in $runtimeScripts) {
  Copy-Item (Join-Path $ScriptDir $s) (Join-Path $AgentScr $s) -Force
}
Write-Host "Copied scripts -> .agent/scripts/" -ForegroundColor Green

# --- Helper: backup-then-write file an toàn -------------------------------
function Ensure-File {
  param([string]$TemplatePath, [string]$DestPath, [string]$Label)
  if (Test-Path $DestPath) {
    $bak = "$DestPath.bak"
    Copy-Item $DestPath $bak -Force
    Write-Host "[merge] $Label đã tồn tại -> backup: $bak (KHÔNG overwrite)" -ForegroundColor Yellow
    Write-Host "        Agent nên merge nội dung template vào file hiện có nếu cần." -ForegroundColor Yellow
    return $false   # đã tồn tại, không ghi đè
  } else {
    Copy-Item $TemplatePath $DestPath -Force
    Write-Host "[new]   tạo $Label" -ForegroundColor Green
    return $true    # vừa tạo mới
  }
}

$agentsDest = Join-Path $Project "AGENTS.md"
$claudeDest = Join-Path $Project "CLAUDE.md"
$ignoreDest = Join-Path $Project ".repomixignore"

$agentsCreated = Ensure-File (Join-Path $ToolboxRoot "templates/AGENTS.md.template")     $agentsDest "AGENTS.md"
Ensure-File (Join-Path $ToolboxRoot "templates/CLAUDE.md.template")     $claudeDest "CLAUDE.md" | Out-Null
Ensure-File (Join-Path $ToolboxRoot "templates/repomixignore.template") $ignoreDest ".repomixignore" | Out-Null

# --- Chèn preset rules vào AGENTS.md (chỉ khi vừa tạo mới) -----------------
if ($agentsCreated) {
  $rules = Get-Content $PresetFile | Where-Object { $_ -match '^\s*-\s+"' } |
           ForEach-Object { "- " + ($_ -replace '^\s*-\s+"(.*)"\s*$', '$1') }
  if ($rules) {
    $block = @("<!-- PRESET-RULES:START -->",
               "## Preset rules ($Preset)","") + $rules + @("","<!-- PRESET-RULES:END -->")
    # Đọc/ghi bằng .NET UTF-8 để không làm hỏng ký tự (Get-Content của PS 5.1 đọc sai UTF-8-no-BOM).
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $content = [System.IO.File]::ReadAllText($agentsDest, $utf8)
    $content = $content -replace '(?s)<!-- PRESET-RULES:START -->.*?<!-- PRESET-RULES:END -->', ($block -join "`r`n")
    [System.IO.File]::WriteAllText($agentsDest, $content, $utf8)
    Write-Host "Injected $Preset rules into AGENTS.md" -ForegroundColor Green
  }
}

# --- Cài .claude/settings.json (enforcement cứng) -------------------------
$claudeDir      = Join-Path $Project ".claude"
$settingsDest   = Join-Path $claudeDir "settings.json"
New-Item -ItemType Directory -Force $claudeDir | Out-Null

# Hook command trỏ tới guard-bash.ps1 trong project (.agent/scripts).
$guardCmd = 'powershell -NoProfile -ExecutionPolicy Bypass -File .agent/scripts/guard-bash.ps1'

if (Test-Path $settingsDest) {
  Copy-Item $settingsDest "$settingsDest.bak" -Force
  Write-Host "[merge] .claude/settings.json đã tồn tại -> backup: $settingsDest.bak (KHÔNG overwrite)" -ForegroundColor Yellow
  Write-Host "        Agent nên merge permissions.ask + hooks.PreToolUse từ template vào file hiện có." -ForegroundColor Yellow
} else {
  $utf8 = New-Object System.Text.UTF8Encoding($false)
  $tpl  = [System.IO.File]::ReadAllText((Join-Path $ToolboxRoot "templates/claude-settings.json.template"), $utf8)
  $tpl  = $tpl -replace '__GUARD_COMMAND__', ($guardCmd -replace '\\','\\')
  [System.IO.File]::WriteAllText($settingsDest, $tpl, $utf8)
  Write-Host "[new]   tạo .claude/settings.json (permissions.ask + PreToolUse guard)" -ForegroundColor Green
}

# --- Chạy doctor -----------------------------------------------------------
Write-Host "`n--- doctor ---" -ForegroundColor Cyan
& (Join-Path $AgentScr "doctor.ps1")

Write-Host "`nBootstrap done. Preset = $Preset" -ForegroundColor Green
Write-Host "Xem lại AGENTS.md (và *.bak nếu có merge) trước khi làm task." -ForegroundColor Cyan
