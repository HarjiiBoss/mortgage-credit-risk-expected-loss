/*
===============================================================================
Project      : Mortgage Credit Risk & Expected Loss
Repository   : mortgage-credit-risk-expected-loss
Author       : Taofeek Salami
Date Created : 2026-12-10
Last Updated : 2026-12-11

Phase        : Phase 2 - Business Analysis
Purpose      : Describe default by vintage and by band, with numerators,
               denominators and 95% Wilson intervals.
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
