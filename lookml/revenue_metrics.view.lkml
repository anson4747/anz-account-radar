# LookML for the approved revenue measures. Written to mirror mart_measures_register.
# Not deployed (no Looker instance); shows how the same definitions would surface in Looker.
view: revenue_metrics_monthly {
  sql_table_name: MARTS.MART_REVENUE_METRICS_MONTHLY ;;

  dimension_group: month {
    type: time
    timeframes: [month, quarter, year]
    sql: ${TABLE}.MONTH_START ;;
  }

  measure: arr_aud {
    label: "ARR (AUD)"
    description: "Annualised value of all active subscriptions at month end. Owner: Chief Financial Officer."
    type: sum
    sql: ${TABLE}.ARR_AUD ;;
    value_format_name: aud_0
  }

  measure: nrr_12m {
    label: "Net Revenue Retention (12 month)"
    description: "ARR today from accounts active 12 months ago divided by their ARR 12 months ago. Owner: Chief Financial Officer."
    type: average
    sql: ${TABLE}.NRR_12M ;;
    value_format_name: percent_1
  }

  measure: grr_12m {
    label: "Gross Revenue Retention (12 month)"
    description: "Losses only, ignores expansion; never above NRR or 100%. Owner: Chief Financial Officer."
    type: average
    sql: ${TABLE}.GRR_12M ;;
    value_format_name: percent_1
  }

  measure: logo_churn_12m {
    label: "Logo Churn (12 month)"
    description: "Share of customers active 12 months ago who are no longer customers. Owner: Chief Customer Officer."
    type: average
    sql: ${TABLE}.LOGO_CHURN_12M ;;
    value_format_name: percent_1
  }

  measure: expansion_arr_12m {
    label: "Expansion ARR (12 month)"
    description: "New ARR from existing customers through new modules or more seats. Owner: Chief Revenue Officer."
    type: sum
    sql: ${TABLE}.EXPANSION_ARR_12M ;;
    value_format_name: aud_0
  }
}

view: account_brief {
  sql_table_name: MARTS.MART_ACCOUNT_BRIEF ;;
  dimension: account_id { primary_key: yes sql: ${TABLE}.ACCOUNT_ID ;; }
  dimension: account_name { sql: ${TABLE}.ACCOUNT_NAME ;; }
  dimension: segment { sql: ${TABLE}.SEGMENT ;; }
  dimension: recommended_play { sql: ${TABLE}.RECOMMENDED_PLAY ;; }
  dimension: renewal_flag { sql: ${TABLE}.RENEWAL_FLAG ;; }
  dimension: health_score { type: number sql: ${TABLE}.HEALTH_SCORE ;; }
  measure: accounts { type: count }
  measure: whitespace_arr_estimate { type: sum sql: ${TABLE}.WHITESPACE_ARR_ESTIMATE ;; value_format_name: aud_0 }
}

explore: account_brief {
  label: "ANZ Account Radar"
  description: "Synthetic demo accounts. Definitions come from the Approved Measures Register."
}
