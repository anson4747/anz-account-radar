# Finish: rebuilds Snowflake with the 11 Dec eval fixes, then pushes to GitHub.
# Run from the project folder:  powershell -ExecutionPolicy Bypass -File scripts\finish.ps1
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$env:SNOWFLAKE_ACCOUNT = "FXDBMUP-ZN05056"
$env:DBT_PROFILES_DIR  = "."
Write-Host "1/2 Rebuilding on Snowflake..."
dbt build --target snowflake
if ($LASTEXITCODE -ne 0) { Write-Host "STOPPED: dbt build failed, nothing pushed. Paste the red lines to Claude." -ForegroundColor Red; exit 1 }
Write-Host "2/2 Pushing to GitHub..."
& (Join-Path $PSScriptRoot "push_github.ps1")
