-- Read only identity for Claude (MCP). Run once as ACCOUNTADMIN: highlight everything (Ctrl+A), then click Run.
-- Claude can SELECT from the MARTS schema only: no raw data, no staging, no writes.
use role ACCOUNTADMIN;

create role if not exists RADAR_READER;
grant usage on warehouse RADAR_WH to role RADAR_READER;
grant usage on database ANZ_ACCOUNT_RADAR to role RADAR_READER;
grant usage on schema ANZ_ACCOUNT_RADAR.MARTS to role RADAR_READER;
grant select on all tables in schema ANZ_ACCOUNT_RADAR.MARTS to role RADAR_READER;
grant select on future tables in schema ANZ_ACCOUNT_RADAR.MARTS to role RADAR_READER;
grant select on all views in schema ANZ_ACCOUNT_RADAR.MARTS to role RADAR_READER;
grant select on future views in schema ANZ_ACCOUNT_RADAR.MARTS to role RADAR_READER;

-- Separate service user so Snowflake's query history shows which queries came from Claude.
-- Same public key as DBT_SVC (one key file on the laptop); a production setup would use its own key.
create user if not exists CLAUDE_MCP_SVC type = service default_role = RADAR_READER default_warehouse = RADAR_WH
  comment = 'Claude Desktop MCP: read only access to ANZ Account Radar marts';
alter user CLAUDE_MCP_SVC set rsa_public_key = 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAsGdDAo/iYWcBGzYt1WuqWvpD+ASvkaYUaF1Y0q7PNj9qmuK6dLWBELTSwyaDZo/hDTeeuF1zrxoGtR71EjYT7VYYczMtiHtRZCvSZlHIrGKiASfOP9svKt9lBMKA/Y1HU1jDxg38LYKfHwUY1CHuYEdzbiS0/D/5hHExJMmIhPZaWx7jNy+nXgRUDfRBPSAHISkQBohh9YzI9frkxSR14bcr56OGfKQdtIdO+IaDInJiunkKQd7XHDyVWtak3KGOfkw431fS+QJEkumlYpgf/u1TwP4T7WrV2VzJBS6KI6V+nGFHAA0nAOtqlhCmwYTnNNw66DojtsEkjOtixIcvtwIDAQAB';
grant role RADAR_READER to user CLAUDE_MCP_SVC;

-- Check: should list the grants Claude has (USAGE on warehouse, database, schema; SELECT on marts)
-- (We stay in ACCOUNTADMIN: your own Google login is not granted RADAR_READER, so "use role RADAR_READER" would fail.)
show grants to role RADAR_READER;
