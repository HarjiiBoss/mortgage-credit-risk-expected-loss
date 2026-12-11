/*
===============================================================================
Project      : Mortgage Credit Risk & Expected Loss
Repository   : mortgage-credit-risk-expected-loss
Author       : Taofeek Salami
Date Created : 2026-12-10
Last Updated : 2026-12-11

Phase        : Phase 2 - Business Analysis
Purpose      : Describe default by vintage and by band, with numerators,
               denominators and 95% Wilson intervals; vintage curves;
               roll rates; late-payment rate; the forbearance rule's effect;
               losses on resolved defaults; extreme loss severity.
Status       : Draft

Business Question
-----------------
Which loans, described only by what is known at origination, carry an expected
loss high enough that a mortgage credit policy should decline them or refer
them for manual review at a cut-off?

Notes
-----
- Engine: DuckDB. Reads clean_loans and clean_performance in
  data/processed/freddie_sflld.duckdb, built by notebooks/02_cleaning_eda.ipynb.
- Every rate uses the Default rule and the outcome window in PROJECT_INFO.md ->
  Analysis Rules. Loans with Zero Balance Code 96 are left out of every rate.
- Band tables leave out the development and out-of-time samples (2016 and 2017
  loans), so no test outcome is seen by predictor before the scorecard bins are
  designed (Credit Risk module, Phase 4). Band tables are grouped by era:
  2006-2008 ("crisis") and 2018-2019 ("post-crisis, descriptive").
- A segment with fewer than 30 defaults or 300 loans is flagged (Analysis Rules
  -> Minimum segment size).
- The script runs in steps, separated by "-- @step" lines; the notebook runs
  each step on its own and prints its title.

===============================================================================
*/

-- @step 1: analysis population and interval macros
-- =============================================================================
-- Every loan except Zero Balance Code 96, with its era. The two macros give the
-- 95% Wilson interval for k defaults in n loans (z = 1.96).
-- =============================================================================
CREATE OR REPLACE VIEW p2_loans AS
SELECT *,
       CASE WHEN vintage IN ('2006', '2007', '2008') THEN 'crisis'
            WHEN vintage IN ('2016', '2017') THEN 'modelling vintages'
            ELSE 'post-crisis, descriptive' END AS era
FROM clean_loans
WHERE sample <> 'excluded';

CREATE OR REPLACE MACRO wilson_lo(k, n) AS
    ((k / n) + 1.96^2 / (2 * n) - 1.96 * sqrt((k / n) * (1 - k / n) / n + 1.96^2 / (4 * n^2)))
    / (1 + 1.96^2 / n);
CREATE OR REPLACE MACRO wilson_hi(k, n) AS
    ((k / n) + 1.96^2 / (2 * n) + 1.96 * sqrt((k / n) * (1 - k / n) / n + 1.96^2 / (4 * n^2)))
    / (1 + 1.96^2 / n);

-- @step 2: portfolio overview
-- =============================================================================
-- One row per vintage: loans in the analysis population, loans left out (code
-- 96), original balance, and the medians of the main origination fields.
-- No outcome.
-- =============================================================================
CREATE OR REPLACE TABLE p2_overview AS
SELECT
    c.vintage,
    COUNT(*) FILTER (WHERE c.sample <> 'excluded') AS loans,
    COUNT(*) FILTER (WHERE c.sample = 'excluded') AS excluded_code_96,
    COUNT(*) FILTER (WHERE c.relief_refinance AND c.sample <> 'excluded') AS relief_refinance,
    ROUND(SUM(c.orig_upb) FILTER (WHERE c.sample <> 'excluded') / 1e6, 1) AS original_balance_musd,
    MEDIAN(c.orig_upb) FILTER (WHERE c.sample <> 'excluded') AS median_loan_amount,
    MEDIAN(c.credit_score) FILTER (WHERE c.sample <> 'excluded') AS median_credit_score,
    MEDIAN(c.ltv) FILTER (WHERE c.sample <> 'excluded') AS median_ltv,
    MEDIAN(c.dti) FILTER (WHERE c.sample <> 'excluded') AS median_dti,
    MEDIAN(c.orig_rate) FILTER (WHERE c.sample <> 'excluded') AS median_rate
FROM clean_loans c
GROUP BY c.vintage
ORDER BY c.vintage;

-- @step 3: default rate by vintage
-- =============================================================================
-- The 24-month default rate of every vintage: defaults, loans, rate and its 95%
-- Wilson interval, in percent. Vintage-level only for 2016 and 2017.
-- =============================================================================
CREATE OR REPLACE TABLE p2_default_by_vintage AS
SELECT
    vintage,
    era,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE defaulted) AS defaults,
    ROUND(100.0 * COUNT(*) FILTER (WHERE defaulted) / COUNT(*), 2) AS default_rate_pct,
    ROUND(100 * wilson_lo(COUNT(*) FILTER (WHERE defaulted)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_low_pct,
    ROUND(100 * wilson_hi(COUNT(*) FILTER (WHERE defaulted)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_high_pct,
    COUNT(*) FILTER (WHERE defaulted) < 30 OR COUNT(*) < 300 AS flagged_small
FROM p2_loans
GROUP BY vintage, era
ORDER BY vintage;

-- @step 4: default rate by band and era
-- =============================================================================
-- For every band and coded field: defaults, loans, rate and interval per era,
-- for the crisis and post-crisis descriptive vintages only. The same table by
-- vintage is kept for reference. band_order lists the bands in their natural
-- order (lowest band first, "above" bands last, "Not available" after them);
-- coded fields keep alphabetical order.
-- =============================================================================
-- 0 = lowest band ("below", "up to"), 1 = numbered band, 2 = "above", 3 = Not available.
CREATE OR REPLACE MACRO band_group(c) AS
    CASE WHEN c = 'Not available' THEN 3
         WHEN c LIKE 'above %' THEN 2
         WHEN c LIKE 'below %' OR c LIKE 'up to %' THEN 0
         ELSE 1 END;
-- The band's leading number ("620-659" -> 620, "100,000-199,999" -> 100000); NULL for codes.
CREATE OR REPLACE MACRO band_value(c) AS
    TRY_CAST(replace(regexp_extract(c, '^[0-9,]+'), ',', '') AS BIGINT);

CREATE OR REPLACE TABLE p2_band_long AS
SELECT * FROM (
    SELECT vintage, era, defaulted,
           credit_score_band, ltv_band, cltv_band, dti_band, loan_amount_band, units_band,
           borrowers_band, mortgage_insurance, first_time_homebuyer, occupancy, channel,
           property_type, loan_purpose
    FROM p2_loans
    WHERE era IN ('crisis', 'post-crisis, descriptive')
) UNPIVOT (category FOR field IN (
    credit_score_band, ltv_band, cltv_band, dti_band, loan_amount_band, units_band,
    borrowers_band, mortgage_insurance, first_time_homebuyer, occupancy, channel,
    property_type, loan_purpose
));

CREATE OR REPLACE TABLE p2_default_by_band AS
SELECT
    era, field, category,
    ROW_NUMBER() OVER (PARTITION BY era, field
                       ORDER BY band_group(category), band_value(category) NULLS LAST, category) AS band_order,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE defaulted) AS defaults,
    ROUND(100.0 * COUNT(*) FILTER (WHERE defaulted) / COUNT(*), 2) AS default_rate_pct,
    ROUND(100 * wilson_lo(COUNT(*) FILTER (WHERE defaulted)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_low_pct,
    ROUND(100 * wilson_hi(COUNT(*) FILTER (WHERE defaulted)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_high_pct,
    COUNT(*) FILTER (WHERE defaulted) < 30 OR COUNT(*) < 300 AS flagged_small
FROM p2_band_long
GROUP BY era, field, category
ORDER BY era, field, band_order;

CREATE OR REPLACE TABLE p2_default_by_band_vintage AS
SELECT
    vintage, field, category,
    ROW_NUMBER() OVER (PARTITION BY vintage, field
                       ORDER BY band_group(category), band_value(category) NULLS LAST, category) AS band_order,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE defaulted) AS defaults,
    ROUND(100.0 * COUNT(*) FILTER (WHERE defaulted) / COUNT(*), 2) AS default_rate_pct,
    ROUND(100 * wilson_lo(COUNT(*) FILTER (WHERE defaulted)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_low_pct,
    ROUND(100 * wilson_hi(COUNT(*) FILTER (WHERE defaulted)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_high_pct,
    COUNT(*) FILTER (WHERE defaulted) < 30 OR COUNT(*) < 300 AS flagged_small
FROM p2_band_long
GROUP BY vintage, field, category
ORDER BY vintage, field, band_order;

-- @step 5: vintage curves
-- =============================================================================
-- Cumulative default rate by month since First Payment Date (month 1 is the
-- First Payment Date month, month 24 the end of the outcome window), one row per
-- vintage and month. Defaulted loans are counted from their first default month;
-- loans that end early without defaulting stay in the denominator. Month 24
-- equals the vintage's 24-month default rate (step 3).
-- =============================================================================
CREATE OR REPLACE TABLE p2_vintage_curves AS
WITH ages AS (
    SELECT vintage, era,
           -- months since First Payment Date, counting that month as 1; NULL if no default
           CASE WHEN defaulted THEN date_diff('month', first_payment, default_month) + 1 END AS default_age
    FROM p2_loans
),
sizes AS (
    SELECT vintage, era, COUNT(*) AS loans FROM ages GROUP BY vintage, era
),
new_defaults AS (
    SELECT vintage, default_age, COUNT(*) AS defaults
    FROM ages WHERE default_age IS NOT NULL
    GROUP BY vintage, default_age
)
SELECT
    s.vintage, s.era, m.range AS month, s.loans,
    COALESCE(SUM(d.defaults), 0)::BIGINT AS cumulative_defaults,   -- SUM returns a 128-bit integer
    ROUND(100.0 * COALESCE(SUM(d.defaults), 0) / s.loans, 3) AS cumulative_default_rate_pct
FROM sizes s
CROSS JOIN range(1, 25) m                          -- months 1 to 24
LEFT JOIN new_defaults d ON d.vintage = s.vintage AND d.default_age <= m.range
GROUP BY s.vintage, s.era, m.range, s.loans
ORDER BY s.vintage, month;

-- Every default month must fall in months 1 to 24 (Phase 1 checked the window).
CREATE OR REPLACE TABLE p2_curve_check AS
SELECT
    COUNT(*) FILTER (WHERE defaulted AND date_diff('month', first_payment, default_month) + 1 NOT BETWEEN 1 AND 24)
        AS defaults_outside_months_1_24
FROM p2_loans;

-- @step 6: roll rates
-- =============================================================================
-- Month-to-month transitions inside the outcome window (months 1 to 24), one
-- matrix per era. A loan's state in month t is its arrears bucket: Current (0),
-- 30 (1), 60 (2), 90 (3) or 120+ (4 or more months delinquent). In month t + 1
-- it is a bucket or an exit: Paid off (code 01), Credit event (code 02, 03, 09
-- or 15, or status RA) or Other exit (any other code). Only consecutive calendar
-- months count. Transitions where either month is a forbearance or disaster
-- month are left out and counted (Analysis Rules -> Forbearance and disaster
-- months).
-- =============================================================================
CREATE OR REPLACE TABLE p2_transitions AS
WITH months AS (
    SELECT
        l.era, p.loan_id, p.period, p.month_on_book, p.status, p.months_delinquent,
        p.zero_balance_code, p.forbearance_or_disaster,
        LEAD(p.period) OVER w AS next_period,
        LEAD(p.status) OVER w AS next_status,
        LEAD(p.months_delinquent) OVER w AS next_months_delinquent,
        LEAD(p.zero_balance_code) OVER w AS next_code,
        LEAD(p.forbearance_or_disaster) OVER w AS next_forbearance
    FROM clean_performance p
    JOIN p2_loans l USING (loan_id)                  -- leaves out code 96 loans
    WHERE p.month_on_book <= 24                      -- only window months are needed
    WINDOW w AS (PARTITION BY p.loan_id ORDER BY p.period)
)
SELECT
    era, loan_id, month_on_book,
    CASE WHEN months_delinquent = 0 THEN 'Current'
         WHEN months_delinquent = 1 THEN '30'
         WHEN months_delinquent = 2 THEN '60'
         WHEN months_delinquent = 3 THEN '90'
         ELSE '120+' END AS from_bucket,
    CASE WHEN next_period IS NULL OR next_period <> CAST(period + INTERVAL 1 MONTH AS DATE) THEN NULL
         WHEN next_code = '01' THEN 'Paid off'
         WHEN next_code IN ('02', '03', '09', '15') OR next_status = 'RA' THEN 'Credit event'
         WHEN next_code IS NOT NULL THEN 'Other exit'
         WHEN next_months_delinquent = 0 THEN 'Current'
         WHEN next_months_delinquent = 1 THEN '30'
         WHEN next_months_delinquent = 2 THEN '60'
         WHEN next_months_delinquent = 3 THEN '90'
         ELSE '120+' END AS to_state,                -- NULL: no record for the next calendar month
    forbearance_or_disaster OR COALESCE(next_forbearance, false) AS forbearance_month
FROM months
WHERE month_on_book BETWEEN 1 AND 23                 -- month t + 1 is at most month 24
  AND zero_balance_code IS NULL                      -- the loan is still active in month t
  AND status <> 'RA';

CREATE OR REPLACE TABLE p2_roll_rates AS
WITH counted AS (
    SELECT era, from_bucket, to_state, COUNT(*) AS transitions
    FROM p2_transitions
    WHERE to_state IS NOT NULL AND NOT forbearance_month
    GROUP BY era, from_bucket, to_state
)
SELECT
    era, from_bucket, to_state, transitions,
    SUM(transitions) OVER (PARTITION BY era, from_bucket) AS from_total,
    ROUND(100.0 * transitions / SUM(transitions) OVER (PARTITION BY era, from_bucket), 2) AS rate_pct
FROM counted
ORDER BY era, list_position(['Current', '30', '60', '90', '120+'], from_bucket),
         list_position(['Current', '30', '60', '90', '120+', 'Paid off', 'Credit event', 'Other exit'], to_state);

-- What was left out, by era.
CREATE OR REPLACE TABLE p2_roll_rate_checks AS
SELECT
    era,
    COUNT(*) AS transitions_in_window,
    COUNT(*) FILTER (WHERE to_state IS NOT NULL AND NOT forbearance_month) AS transitions_used,
    COUNT(*) FILTER (WHERE to_state IS NOT NULL AND forbearance_month) AS left_out_forbearance_or_disaster,
    COUNT(*) FILTER (WHERE to_state IS NULL) AS left_out_no_next_month
FROM p2_transitions
GROUP BY era
ORDER BY era;

-- @step 7: late-payment rate and the forbearance rule's effect
-- =============================================================================
-- Late-payment rate, ever 60+ days (PROJECT_INFO.md -> Planned Success Metrics):
-- loans 60 or more days delinquent (status 02 or higher, or RA) in at least one
-- window month that is not a forbearance or disaster month. Reported under its
-- own name; it is not a default rate.
-- Forbearance rule effect: the Default rule recomputed as if forbearance and
-- disaster months counted toward condition (a), compared with the rule as set.
-- =============================================================================
-- A loan first reported after its window ended has no window month; it stays in
-- the population as not late and not defaulted, as in the Default rule (A-003).
CREATE OR REPLACE TABLE p2_loan_window_flags AS
SELECT
    l.vintage, l.era, l.loan_id, l.defaulted, l.default_month,
    COUNT(p.period) AS window_months,
    COALESCE(BOOL_OR((p.months_delinquent >= 2 OR p.status = 'RA') AND NOT p.forbearance_or_disaster), false)
        AS late_60,
    -- First default month if forbearance and disaster months counted (conditions a, b, c).
    MIN(p.period) FILTER (WHERE p.months_delinquent >= 3 OR p.status = 'RA'
                             OR p.zero_balance_code IN ('02', '03', '09', '15'))
        AS default_month_without_rule
FROM p2_loans l
LEFT JOIN clean_performance p ON p.loan_id = l.loan_id AND p.in_window
GROUP BY l.vintage, l.era, l.loan_id, l.defaulted, l.default_month;

-- Loans with no window month, by vintage: those first reported after the window
-- ended (with how late), and those with no performance record at all from the
-- First Payment Date on.
CREATE OR REPLACE TABLE p2_no_window_loans AS
SELECT
    f.vintage,
    COUNT(*) AS loans_without_window_month,
    COUNT(*) FILTER (WHERE first_record.month_on_book IS NOT NULL) AS first_reported_after_window,
    COUNT(*) FILTER (WHERE first_record.month_on_book IS NULL) AS no_performance_record,
    MIN(first_record.month_on_book) AS earliest_first_record_month,
    MAX(first_record.month_on_book) AS latest_first_record_month
FROM p2_loan_window_flags f
LEFT JOIN (SELECT loan_id, MIN(month_on_book) AS month_on_book
           FROM clean_performance GROUP BY loan_id) first_record USING (loan_id)
WHERE f.window_months = 0
GROUP BY f.vintage
ORDER BY f.vintage;

CREATE OR REPLACE TABLE p2_late_payment_by_vintage AS
SELECT
    vintage, era,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE late_60) AS late_60_loans,
    ROUND(100.0 * COUNT(*) FILTER (WHERE late_60) / COUNT(*), 2) AS late_60_rate_pct,
    ROUND(100 * wilson_lo(COUNT(*) FILTER (WHERE late_60)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_low_pct,
    ROUND(100 * wilson_hi(COUNT(*) FILTER (WHERE late_60)::DOUBLE, COUNT(*)::DOUBLE), 2) AS ci_high_pct,
    COUNT(*) FILTER (WHERE late_60 AND NOT defaulted) AS late_60_not_defaulted,
    COUNT(*) FILTER (WHERE defaulted AND NOT late_60) AS defaulted_not_late_60
FROM p2_loan_window_flags
GROUP BY vintage, era
ORDER BY vintage;

CREATE OR REPLACE TABLE p2_forbearance_effect AS
SELECT
    vintage, era,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE defaulted) AS defaults_with_rule,
    COUNT(*) FILTER (WHERE default_month_without_rule IS NOT NULL) AS defaults_without_rule,
    COUNT(*) FILTER (WHERE default_month_without_rule IS NOT NULL AND NOT defaulted) AS reclassified_not_defaulted,
    COUNT(*) FILTER (WHERE defaulted AND default_month_without_rule < default_month) AS default_month_later_with_rule,
    ROUND(100.0 * COUNT(*) FILTER (WHERE defaulted) / COUNT(*), 2) AS default_rate_with_rule_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE default_month_without_rule IS NOT NULL) / COUNT(*), 2) AS default_rate_without_rule_pct
FROM p2_loan_window_flags
GROUP BY vintage, era
ORDER BY vintage;

-- @step 8: losses on resolved defaults
-- =============================================================================
-- For each vintage: defaults, resolved and unresolved defaults (Analysis Rules
-- -> Resolved default; A-005), EAD and Actual Loss on resolved defaults, and loss
-- severity (LGD = loss / EAD) uncapped: exposure-weighted, median, and the
-- counts below 0 and above 1. Resolution is followed to the end of the data.
-- The cap rule is set in Phase 3 (step 3.4), before Phase 4 computes expected loss.
-- =============================================================================
CREATE OR REPLACE TABLE p2_losses_by_vintage AS
SELECT
    vintage, era,
    COUNT(*) FILTER (WHERE defaulted) AS defaults,
    COUNT(*) FILTER (WHERE defaulted AND resolved) AS resolved,
    COUNT(*) FILTER (WHERE defaulted AND resolved AND final_code = '01') AS resolved_paid_off,
    COUNT(*) FILTER (WHERE defaulted AND resolved AND final_code <> '01') AS resolved_credit_event,
    COUNT(*) FILTER (WHERE defaulted AND NOT resolved) AS unresolved,
    COUNT(*) FILTER (WHERE defaulted AND NOT resolved AND final_code IS NULL) AS unresolved_still_active,
    COUNT(*) FILTER (WHERE defaulted AND NOT resolved AND final_code = '16') AS unresolved_reperforming_sale,
    COUNT(*) FILTER (WHERE defaulted AND NOT resolved AND final_code IN ('02', '03', '09', '15')) AS unresolved_loss_blank,
    ROUND(SUM(ead) FILTER (WHERE defaulted AND resolved) / 1e6, 2) AS resolved_ead_musd,
    ROUND(SUM(loss) FILTER (WHERE defaulted AND resolved) / 1e6, 2) AS resolved_loss_musd,
    -- Exposure-weighted LGD: total loss over total EAD (Analysis Rules -> LGD).
    ROUND(100 * SUM(loss) FILTER (WHERE defaulted AND resolved AND ead > 0)
              / SUM(ead) FILTER (WHERE defaulted AND resolved AND ead > 0), 2) AS lgd_exposure_weighted_pct,
    ROUND(100 * MEDIAN(lgd) FILTER (WHERE defaulted AND resolved), 2) AS lgd_median_pct,
    ROUND(100 * MEDIAN(lgd) FILTER (WHERE defaulted AND resolved AND final_code <> '01'), 2) AS lgd_median_credit_event_pct,
    COUNT(*) FILTER (WHERE defaulted AND resolved AND lgd IS NULL) AS resolved_without_lgd,
    COUNT(*) FILTER (WHERE lgd < 0) AS lgd_below_0,
    COUNT(*) FILTER (WHERE lgd > 1) AS lgd_above_1
FROM p2_loans
GROUP BY vintage, era
ORDER BY vintage;

-- @step 9: extreme loss severity and reporting months
-- =============================================================================
-- Spread of LGD by era for defaults resolved through a credit event, and what the
-- cases above 1 look like next to the rest: median EAD and the loss components on
-- the final record as a share of EAD, signed as Freddie Mac reports them. Values
-- are described only; the cap rule is set at step 3.4.
-- Loans reported in each month on book (1 to 24) by vintage, to check for gaps
-- or spikes in the monthly counts.
-- =============================================================================
CREATE OR REPLACE TABLE p2_lgd_distribution AS
WITH credit_events AS (
    SELECT l.era, l.lgd, l.ead,
           f.total_expenses / l.ead AS expenses_share,
           f.delinquent_accrued_interest / l.ead AS interest_share,
           f.net_sales_proceeds / l.ead AS proceeds_share
    FROM p2_loans l
    JOIN clean_performance f ON f.loan_id = l.loan_id AND f.period = l.final_month   -- the final record
    WHERE l.defaulted AND l.resolved AND l.final_code <> '01' AND l.ead > 0
)
SELECT
    era,
    COUNT(*) AS credit_event_resolutions,
    ROUND(100 * MIN(lgd), 2) AS lgd_min_pct,
    ROUND(100 * quantile_cont(lgd, 0.05), 2) AS lgd_p05_pct,
    ROUND(100 * quantile_cont(lgd, 0.25), 2) AS lgd_p25_pct,
    ROUND(100 * quantile_cont(lgd, 0.50), 2) AS lgd_p50_pct,
    ROUND(100 * quantile_cont(lgd, 0.75), 2) AS lgd_p75_pct,
    ROUND(100 * quantile_cont(lgd, 0.95), 2) AS lgd_p95_pct,
    ROUND(100 * MAX(lgd), 2) AS lgd_max_pct,
    COUNT(*) FILTER (WHERE lgd > 1) AS above_1,
    ROUND(MEDIAN(ead) FILTER (WHERE lgd > 1)) AS median_ead_above_1,
    ROUND(MEDIAN(ead) FILTER (WHERE lgd <= 1)) AS median_ead_up_to_1,
    ROUND(100 * MEDIAN(expenses_share) FILTER (WHERE lgd > 1), 2) AS median_expenses_pct_ead_above_1,
    ROUND(100 * MEDIAN(expenses_share) FILTER (WHERE lgd <= 1), 2) AS median_expenses_pct_ead_up_to_1,
    ROUND(100 * MEDIAN(interest_share) FILTER (WHERE lgd > 1), 2) AS median_interest_pct_ead_above_1,
    ROUND(100 * MEDIAN(interest_share) FILTER (WHERE lgd <= 1), 2) AS median_interest_pct_ead_up_to_1,
    ROUND(100 * MEDIAN(proceeds_share) FILTER (WHERE lgd > 1), 2) AS median_proceeds_pct_ead_above_1,
    ROUND(100 * MEDIAN(proceeds_share) FILTER (WHERE lgd <= 1), 2) AS median_proceeds_pct_ead_up_to_1
FROM credit_events
GROUP BY era
ORDER BY era;

CREATE OR REPLACE TABLE p2_loans_by_month AS
SELECT l.vintage, p.month_on_book, COUNT(*) AS loans_reported
FROM clean_performance p
JOIN p2_loans l USING (loan_id)
WHERE p.month_on_book BETWEEN 1 AND 24
GROUP BY l.vintage, p.month_on_book
ORDER BY l.vintage, p.month_on_book;
