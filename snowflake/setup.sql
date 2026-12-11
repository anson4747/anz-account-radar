-- ANZ Account Radar: one time Snowflake setup.
-- Run top to bottom in a Snowsight worksheet as ACCOUNTADMIN (trial account, no card).
-- Design: least privilege role for dbt, X-Small warehouse that suspends after 60s,
-- and a resource monitor so the project can never burn the trial credits by accident.

use role ACCOUNTADMIN;

-- 1. Compute: smallest warehouse, pay only while a query runs
create warehouse if not exists RADAR_WH
  warehouse_size = 'XSMALL'
  auto_suspend = 60
  auto_resume = true
  initially_suspended = true
  comment = 'ANZ Account Radar dbt builds and Cortex calls';

-- 2. Cost guard: notify at 50% and 80%, suspend the warehouse at 100% of 20 credits a month
create resource monitor if not exists RADAR_MONITOR
  with credit_quota = 20
  frequency = monthly
  start_timestamp = immediately
  triggers on 50 percent do notify
           on 80 percent do notify
           on 100 percent do suspend;

alter warehouse RADAR_WH set resource_monitor = RADAR_MONITOR;

-- 3. Storage: one database, dbt creates RAW, STAGING, INTERMEDIATE and MARTS schemas inside it
create database if not exists ANZ_ACCOUNT_RADAR comment = 'ANZ Account Radar (real public data + labelled synthetic data)';

-- 4. Least privilege: dbt runs as RADAR_DEVELOPER, not ACCOUNTADMIN
create role if not exists RADAR_DEVELOPER;
grant usage, operate on warehouse RADAR_WH to role RADAR_DEVELOPER;
grant usage, create schema on database ANZ_ACCOUNT_RADAR to role RADAR_DEVELOPER;
grant database role SNOWFLAKE.CORTEX_USER to role RADAR_DEVELOPER;
grant role RADAR_DEVELOPER to role SYSADMIN;

set my_user = current_user();
grant role RADAR_DEVELOPER to user identifier($my_user);

-- 5. MFA: lets dbt reuse one MFA approval for a few hours instead of a push on every connection
alter account set allow_client_mfa_caching = true;

-- 6. Cortex check (run as the dbt role). Should return a label such as 'billing'.
use role RADAR_DEVELOPER;
use warehouse RADAR_WH;
-- New accounts must use AI Functions (AI_CLASSIFY, AI_SENTIMENT); legacy SNOWFLAKE.CORTEX.* is blocked.
select ai_classify('Billing export failed again', ['billing', 'rostering']):labels[0]::string as label,
       ai_classify('This is the third time the claim was rejected', ['positive', 'neutral', 'negative', 'very negative, at risk of leaving']):labels[0]::string as sentiment;
-- AI_SENTIMENT is blocked on trial accounts; sentiment uses AI_CLASSIFY with sentiment labels instead.

-- 7. Only if step 6 errors with "not available in region": switch back to ACCOUNTADMIN and run this, then rerun step 6.
--    Trade off to state in the interview: prompts are processed outside Sydney; no data is stored there.
-- use role ACCOUNTADMIN;
-- alter account set cortex_enabled_cross_region = 'ANY_REGION';
