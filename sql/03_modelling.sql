/*
===============================================================================
Project      : Mortgage Credit Risk & Expected Loss
Repository   : mortgage-credit-risk-expected-loss
Author       : Taofeek Salami
Date Created : 2026-12-12
Last Updated : 2026-12-12

Phase        : Phase 4 - Advanced Analytics & Modelling
Purpose      : Build the modelling population, the samples the scorecard
               is trained and tested on, and the sensitivity outcomes.
Status       : Draft

Business Question
-----------------
Which loans, described only by what is known at origination, carry an expected
loss high enough that a mortgage credit policy should decline them or refer
them for manual review at a cut-off?

Notes
-----
- Engine: DuckDB. Reads clean_loans and clean_performance in
  data/processed/freddie_sflld.duckdb.
- Every method setting comes from docs/phase_03_method_selection.md, fixed
  before this file was written. Bins, variables and cut-offs are designed on
  the training part only (Credit Risk module, Phase 4).
- Loan-level tables stay in the database file, which Git ignores; only
  aggregated counts are saved to outputs/ (data terms).
- The script runs in steps, separated by "-- @step" lines; the notebook runs
  each step on its own and prints its title.

===============================================================================
*/

-- @step 1: modelling population
-- =============================================================================
-- Development and out-of-time loans (PROJECT_INFO.md -> Analysis Rules ->
-- Development and out-of-time samples). Revision 1.3: a loan with no
-- performance month inside its window has no observed outcome and is left out;
-- it is counted here.
-- =============================================================================
CREATE OR REPLACE TABLE p4_population AS
SELECT
    l.*,
    COALESCE(w.window_months, 0) AS window_months,
    COALESCE(w.window_months, 0) > 0 AS observed_window
FROM clean_loans l
LEFT JOIN (
    SELECT loan_id, COUNT(*) AS window_months
    FROM clean_performance
    WHERE in_window
    GROUP BY loan_id
) w USING (loan_id)
WHERE l.sample IN ('development', 'out-of-time');

CREATE OR REPLACE TABLE p4_population_counts AS
SELECT
    sample,
    COUNT(*) AS loans_in_sample,
    COUNT(*) FILTER (WHERE NOT observed_window) AS left_out_no_window_month,
    COUNT(*) FILTER (WHERE observed_window) AS loans_kept,
    COUNT(*) FILTER (WHERE observed_window AND defaulted) AS defaults_kept
FROM p4_population
GROUP BY sample
ORDER BY sample;

-- @step 2: sensitivity outcomes and downturn LGD
-- =============================================================================
-- Sensitivity checks fixed in the Phase 3 validation plan before the samples
-- were drawn. For out-of-time loans, alternative outcomes over the same window:
--   main            the Default rule as set (recomputed, to check it matches)
--   default_180     condition (a) at 180+ days (status 06 or higher) instead of 90+
--   forbearance     forbearance and disaster months counted toward condition (a)
--   early_payoff    paid off (code 01) inside the window without defaulting
-- A blank Zero Balance Code counts as no code (COALESCE), so every flag is true or false.
-- Conditions (b) RA and (c) Zero Balance Codes 02, 03, 09, 15 apply in all.
-- Downturn LGD: exposure-weighted, floored at 0, over resolved defaults of the
-- crisis vintages (2006-2008), code 96 loans left out.
-- =============================================================================
CREATE OR REPLACE TABLE p4_sensitivity_outcomes AS
SELECT
    p.loan_id,
    COALESCE(p.defaulted, false) AS defaulted,
    BOOL_OR((c.months_delinquent >= 3 AND NOT c.forbearance_or_disaster)
            OR c.status = 'RA' OR COALESCE(c.zero_balance_code IN ('02', '03', '09', '15'), false)) AS main,
    BOOL_OR((c.months_delinquent >= 6 AND NOT c.forbearance_or_disaster)
            OR c.status = 'RA' OR COALESCE(c.zero_balance_code IN ('02', '03', '09', '15'), false)) AS default_180,
    BOOL_OR(c.months_delinquent >= 3
            OR c.status = 'RA' OR COALESCE(c.zero_balance_code IN ('02', '03', '09', '15'), false)) AS forbearance,
    COALESCE(BOOL_OR(c.zero_balance_code = '01'), false) AS paid_off_in_window
FROM p4_population p
JOIN p4_parts s USING (loan_id)
JOIN clean_performance c ON c.loan_id = p.loan_id AND c.in_window
WHERE s.part = 'out-of-time'
GROUP BY p.loan_id, p.defaulted;

CREATE OR REPLACE TABLE p4_downturn_lgd AS
SELECT
    COUNT(*) AS resolved_defaults,
    COUNT(*) FILTER (WHERE final_code <> '01') AS credit_events,
    SUM(ead * GREATEST(loss / ead, 0)) / SUM(ead) AS lgd
FROM clean_loans
WHERE vintage IN ('2006', '2007', '2008') AND NOT defect_96
  AND defaulted AND resolved AND ead > 0;
