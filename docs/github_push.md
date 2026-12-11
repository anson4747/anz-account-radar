# Push to GitHub (2 minutes)

The empty public repo already exists: https://github.com/anson4747/anz-account-radar

PowerShell, in the project folder:

```
powershell -ExecutionPolicy Bypass -File scripts\push_github.ps1
```

The script stages everything, then stops before committing if any key, `.p8`, `radar.duckdb`, `target` or `logs`
file is staged. If GitHub asks you to sign in, a browser window opens: approve it.
