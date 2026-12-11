# Connect Claude to the Radar (about 10 minutes)

Two ways. Use Option A for the interview demo: it works offline from the local build and never touches a paid service.

## Option A: Claude Desktop + local DuckDB (recommended for the demo)

1. Install `uv` once: `pip install uv`
2. Build the project so `radar.duckdb` exists: `DBT_PROFILES_DIR=. dbt build`
3. Claude Desktop → Settings → Developer → Edit Config, and add (use the full path to your `radar.duckdb`):

```json
{
  "mcpServers": {
    "anz-radar": {
      "command": "uvx",
      "args": ["mcp-server-motherduck", "--db-path", "C:\\full\\path\\to\\anz-account-radar\\radar.duckdb", "--read-only"]
    }
  }
}
```

4. Restart Claude Desktop. The server is read only: Claude can query, never change, the data.
5. Add the skill: zip the folder `skill/anz-account-brief` and upload it in Claude → Settings → Capabilities → Skills (or paste SKILL.md into a Project's instructions if skills upload is not available on your plan).
6. Test: ask "What is our NRR?" It should query `marts.mart_measures_register` first, then `marts.mart_revenue_metrics_monthly`, and quote the definition and owner.

## Option B: Claude Desktop + Snowflake (live warehouse, about 15 minutes)

Claude connects as its own read only service user (CLAUDE_MCP_SVC, role RADAR_READER): SELECT on the MARTS
schema only, key pair login, no password. The MCP server also blocks every statement type except SELECT.
Note: this uses the Snowflake Labs MCP server (`snowflake-labs-mcp`), which Snowflake has marked deprecated in
favour of its managed MCP server. It is the simplest route on a trial account; in a paid account use the managed
MCP server with the same role.

1. Snowflake: open `snowflake/claude_reader.sql`, paste into a worksheet, highlight everything (Ctrl+A), click Run.
   The last result is a grants table: 3 USAGE rows (warehouse, database, schema) and SELECT on each mart table. Done 11 Dec 2026 (11 rows).
2. PowerShell, in the project folder: `powershell -ExecutionPolicy Bypass -File scripts\connect_claude.ps1`
   It installs uv, adds the `anz-radar-snowflake` block to Claude Desktop's config (backup kept as `.bak`), and
   downloads the MCP server once. Then fully quit Claude (system tray, Quit) and reopen.
3. Manual alternative: Claude Desktop, Settings, Developer, Edit Config, paste `claude/claude_desktop_config.snowflake.json`.
   The config runs `python -m uv tool run` instead of `uvx`, so it works even when uv's folder is not on PATH,
   and sets `--authenticator SNOWFLAKE_JWT` for key pair login.
4. Settings, Capabilities, Skills: upload `claude/anz-account-brief-skill.zip`.
5. Test in a new chat: "What is our NRR?" Claude should query `ANZ_ACCOUNT_RADAR.MARTS.MART_MEASURES_REGISTER`
   first, then the revenue mart, and quote the definition and owner.

If `python` is not found by Claude Desktop: replace `"command": "python"` with the full path from `where.exe python` (double backslashes).

## Running the evaluation

1. Open a fresh chat with the skill and connector enabled.
2. Paste `eval/eval_prompt.md` (everything below the line) into one new chat. It asks all 25 questions from
   `eval/golden_questions.csv`, each to be treated independently. One run (decided 9 Dec).
3. Fill `eval/score_sheet.csv` with y or n per check (leave blank where a check does not apply).
4. Run `python eval/score.py`. Record the score and every failure with its fix in `eval/results.md`.
