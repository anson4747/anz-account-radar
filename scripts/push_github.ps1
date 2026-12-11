# Pushes the project to https://github.com/anson4747/anz-account-radar (repo already created, empty).
# Run from the project folder:  powershell -ExecutionPolicy Bypass -File scripts\push_github.ps1
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
if (-not (Test-Path ".git")) { git init | Out-Null }
if (-not (git config user.name))  { git config user.name "Anson Sebastian" }
if (-not (git config user.email)) { git config user.email "anson4747@users.noreply.github.com" }
git add .
$staged = git diff --cached --name-only
$bad = $staged | Where-Object { $_ -match '\.snowflake_keys|\.p8$|radar\.duckdb|^target/|^logs/|\.env$' }
if ($bad) { Write-Host "STOPPED: secret or build files staged:" -ForegroundColor Red; $bad; git reset | Out-Null; exit 1 }
Write-Host ("Safety check passed: " + ($staged | Measure-Object).Count + " files, no keys or build output.") -ForegroundColor Green
git commit -m "ANZ Account Radar: governed revenue measures on Snowflake and dbt, Claude skill with eval" | Out-Null
git branch -M main
if (-not (git remote)) { git remote add origin https://github.com/anson4747/anz-account-radar.git }
git push -u origin main
Write-Host "DONE: https://github.com/anson4747/anz-account-radar" -ForegroundColor Green
