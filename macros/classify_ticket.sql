{#
  Ticket theme and sentiment, dispatched by warehouse.
  - Snowflake: Cortex AI functions inside the governed pipeline.
  - DuckDB (local): a transparent keyword fallback so the project runs anywhere.
  Both return the same labels so every downstream model and test is identical.
#}

{% macro ticket_theme(text_col) %}
  {{ return(adapter.dispatch('ticket_theme', 'anz_account_radar')(text_col)) }}
{% endmacro %}

{% macro snowflake__ticket_theme(text_col) %}
  {% if not var('use_cortex', false) %}{{ return(keyword_theme(text_col, 'regexp_like')) }}{% endif %}
  ai_classify(
    {{ text_col }},
    ['billing', 'rostering', 'ndis', 'clinical', 'how_to']
  ):labels[0]::string
{% endmacro %}

{% macro default__ticket_theme(text_col) %}
  {{ return(keyword_theme(text_col, 'regexp_matches')) }}
{% endmacro %}

{# Transparent keyword rules, shared by DuckDB and by Snowflake when Cortex is switched off (var use_cortex) #}
{% macro keyword_theme(text_col, rx) %}
  case
    when lower({{ text_col }}) like '%ndis%' then 'ndis'
    when {{ rx_contains(text_col, 'claim|invoice|billing|statement|contribution', rx) }} then 'billing'
    when {{ rx_contains(text_col, 'roster|shift|vacant visit|visit time', rx) }} then 'rostering'
    when {{ rx_contains(text_col, 'care plan|progress note|assessment field', rx) }} then 'clinical'
    else 'how_to'
  end
{% endmacro %}


{% macro ticket_sentiment(text_col) %}
  {{ return(adapter.dispatch('ticket_sentiment', 'anz_account_radar')(text_col)) }}
{% endmacro %}

{# Returns a score from -1 (negative) to 1 (positive).
   Snowflake: AI_SENTIMENT is not available on trial accounts, so sentiment uses AI_CLASSIFY
   with fixed sentiment labels; each label maps to a fixed score so downstream models are unchanged. #}
{% macro snowflake__ticket_sentiment(text_col) %}
  {% if not var('use_cortex', false) %}{{ return(keyword_sentiment(text_col, 'regexp_like')) }}{% endif %}
  case ai_classify(
         {{ text_col }},
         ['positive', 'neutral', 'negative', 'very negative, at risk of leaving']
       ):labels[0]::string
    when 'positive' then 0.4
    when 'negative' then -0.5
    when 'very negative, at risk of leaving' then -0.8
    else 0.0
  end
{% endmacro %}

{% macro default__ticket_sentiment(text_col) %}
  {{ return(keyword_sentiment(text_col, 'regexp_matches')) }}
{% endmacro %}

{% macro keyword_sentiment(text_col, rx) %}
  case
    when {{ rx_contains(text_col, 'considering other options|ceo is asking', rx) }} then -0.8
    when {{ rx_contains(text_col, 'third time|frustrating|failed|rejected|blocked', rx) }} then -0.5
    when {{ rx_contains(text_col, 'thanks|not urgent', rx) }} then 0.4
    else 0.0
  end
{% endmacro %}

{% macro is_severe(text_col) %}
  (lower({{ text_col }}) like '%considering other options%'
   or lower({{ text_col }}) like '%ceo is asking%'
   or lower({{ text_col }}) like '%third time%')
{% endmacro %}

{# Substring regex match: DuckDB regexp_matches is unanchored, Snowflake regexp_like matches the whole string #}
{% macro rx_contains(text_col, pattern, rx) %}
  {%- if rx == 'regexp_like' -%}
    regexp_like(lower({{ text_col }}), '.*({{ pattern }}).*', 's')
  {%- else -%}
    regexp_matches(lower({{ text_col }}), '{{ pattern }}')
  {%- endif -%}
{% endmacro %}
