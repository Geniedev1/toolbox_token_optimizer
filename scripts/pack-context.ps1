#requires -Version 5.1
<#
.SYNOPSIS
  Sinh context nén bằng repomix để phân tích cấp module.
.NOTES
  Version repomix được PIN để hành vi ổn định. Đổi $RepomixVersion khi muốn nâng.
#>
param(
  [string]$Path = ".",
  [string]$Output = ".agent/context/context.xml",
  [switch]$Compress = $true
)
$ErrorActionPreference = "Stop"

# Pin version thay vì @latest để tránh đổi behavior bất ngờ.
$RepomixVersion = "0.2.45"

if (-not (Get-Command npx -ErrorAction SilentlyContinue)) {
  Write-Error "npx not found. Cài Node.js trước hoặc dùng tool pack khác."
  exit 1
}

New-Item -ItemType Directory -Force (Split-Path $Output -Parent) | Out-Null

$args = @("--yes", "repomix@$RepomixVersion", $Path, "--output", $Output)
if ($Compress) { $args += "--compress" }

Write-Host "Packing context (repomix@$RepomixVersion) from '$Path' ..." -ForegroundColor Cyan
& npx @args

if ($LASTEXITCODE -eq 0) {
  Write-Host "Context packed to $Output" -ForegroundColor Green
} else {
  Write-Error "repomix failed (exit $LASTEXITCODE)."
  exit $LASTEXITCODE
}
