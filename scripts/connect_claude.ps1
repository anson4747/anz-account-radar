# One step setup: installs uv and adds the Snowflake connection to Claude Desktop.
# Run from the project folder:  powershell -ExecutionPolicy Bypass -File scripts\connect_claude.ps1
$ErrorActionPreference = "Stop"
Write-Host "1/3 Installing uv..."
python -m pip install --quiet --upgrade uv
python -m uv --version

Write-Host "2/3 Adding anz-radar-snowflake to Claude Desktop config..."
$cfgDir  = Join-Path $env:APPDATA "Claude"
$cfgPath = Join-Path $cfgDir "claude_desktop_config.json"
New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
$new = Get-Content -Raw (Join-Path $PSScriptRoot "..\claude\claude_desktop_config.snowflake.json") | ConvertFrom-Json
if (Test-Path $cfgPath) {
    Copy-Item $cfgPath "$cfgPath.bak" -Force
    $raw = Get-Content -Raw $cfgPath
    if ([string]::IsNullOrWhiteSpace($raw)) { $cfg = [pscustomobject]@{} } else { $cfg = $raw | ConvertFrom-Json }
} else { $cfg = [pscustomobject]@{} }
if (-not ($cfg.PSObject.Properties.Name -contains "mcpServers")) {
    $cfg | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([pscustomobject]@{})
}
$cfg.mcpServers | Add-Member -NotePropertyName "anz-radar-snowflake" -NotePropertyValue $new.mcpServers."anz-radar-snowflake" -Force
$json = $cfg | ConvertTo-Json -Depth 20
[System.IO.File]::WriteAllText($cfgPath, $json, (New-Object System.Text.UTF8Encoding($false)))

Write-Host "3/3 Warming up the Snowflake MCP server (first download takes a minute)..."
python -m uv tool run snowflake-labs-mcp --help | Select-Object -First 3

Write-Host ""
Write-Host "DONE. Now fully quit Claude Desktop (right click the tray icon, Quit) and reopen it."
