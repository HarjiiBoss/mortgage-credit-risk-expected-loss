/*
===============================================================================
Project      : Mortgage Credit Risk & Expected Loss
Repository   : mortgage-credit-risk-expected-loss
Author       : Taofeek Salami
Date Created : 2026-12-12
Last Updated : 2026-12-12

Phase        : Phase 4 - Advanced Analytics & Modelling
Purpose      : Build the modelling population and the samples the scorecard
               is trained and tested on.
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
