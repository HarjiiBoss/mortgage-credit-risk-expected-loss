/*
===============================================================================
Project      : Mortgage Credit Risk & Expected Loss
Repository   : mortgage-credit-risk-expected-loss
Author       : Taofeek Salami
Date Created : 2026-12-10
Last Updated : 2026-12-11

Phase        : Phase 1 - Data Loading, Cleaning & Exploration
Purpose      : Load the 14 sample files into a raw layer with every column as
               text, and check the files' shape and dates before any cleaning.
Status       : Draft

Business Question
-----------------
Which loans, described only by what is known at origination, carry an expected
loss high enough that a mortgage credit policy should decline them or refer
them for manual review at a cut-off?

Notes
-----
- Engine: DuckDB. The database file is data/processed/freddie_sflld.duckdb,
  opened from notebooks/01_data_loading.ipynb, so there is no USE statement.
- The notebook sets file_search_path to the project root, so the paths below
  are relative to it (data/raw/sample_YYYY/ ...).
- The files are pipe-delimited with no header row. Column names and order come
  from the Freddie Mac file layout effective July 2026 (31 origination fields,
  35 performance fields). Every column is loaded as VARCHAR, so DuckDB converts
  nothing on the way in; conversions are separate, explicit steps.
- quote = '' and escape = '' turn off quote handling: the files do not quote
  fields, and a stray quote character must not merge two fields.
- strict_mode stops the load if any line has a different number of fields.
- The script runs in steps, separated by "-- @step" lines; the notebook runs
  each step on its own and checks its result.

===============================================================================
*/

-- @step 1: raw origination table
-- =============================================================================
-- One row per loan, one file per vintage. source_file keeps the path relative to
-- data/raw/, the form used in data/raw/SHA256SUMS.txt.
-- =============================================================================
CREATE OR REPLACE TABLE raw_origination AS
SELECT
    regexp_extract(filename, 'sample_[0-9]{4}/[^/]+$') AS source_file,
    * EXCLUDE (filename)
FROM read_csv(
    'data/raw/sample_*/sample_orig_*.txt',
    delim = '|', header = false, quote = '', escape = '',
    strict_mode = true, filename = true,
    columns = {
        'fico': 'VARCHAR',                    -- 1  Classic FICO score
        'first_payment_date': 'VARCHAR',      -- 2  YYYYMM
        'first_time_homebuyer': 'VARCHAR',    -- 3
        'maturity_date': 'VARCHAR',           -- 4  YYYYMM
        'msa': 'VARCHAR',                     -- 5  metropolitan area code
        'mi_pct': 'VARCHAR',                  -- 6  mortgage insurance %
        'num_units': 'VARCHAR',               -- 7
        'occupancy': 'VARCHAR',               -- 8
        'cltv': 'VARCHAR',                    -- 9  original combined LTV
        'dti': 'VARCHAR',                     -- 10 original debt-to-income
        'orig_upb': 'VARCHAR',                -- 11 original loan amount
        'ltv': 'VARCHAR',                     -- 12 original LTV
        'orig_rate': 'VARCHAR',               -- 13 original interest rate
        'channel': 'VARCHAR',                 -- 14
        'prepay_penalty': 'VARCHAR',          -- 15
        'amortization_type': 'VARCHAR',       -- 16
        'property_state': 'VARCHAR',          -- 17
        'property_type': 'VARCHAR',           -- 18
        'postal_code': 'VARCHAR',             -- 19 first three digits
        'loan_id': 'VARCHAR',                 -- 20 joins to the performance file
        'loan_purpose': 'VARCHAR',            -- 21
        'orig_term': 'VARCHAR',               -- 22 months
        'num_borrowers': 'VARCHAR',           -- 23
        'seller_name': 'VARCHAR',             -- 24
        'super_conforming': 'VARCHAR',        -- 25
        'pre_harp_loan_id': 'VARCHAR',        -- 26
        'special_program': 'VARCHAR',         -- 27
        'harp_indicator': 'VARCHAR',          -- 28 Relief Refinance indicator
        'valuation_method': 'VARCHAR',        -- 29
        'interest_only': 'VARCHAR',           -- 30
        'vantage_score_4': 'VARCHAR'          -- 31 VantageScore 4.0
    }
);

-- @step 2: raw performance table
-- =============================================================================
-- One row per loan per reporting month.
-- =============================================================================
CREATE OR REPLACE TABLE raw_performance AS
SELECT
    regexp_extract(filename, 'sample_[0-9]{4}/[^/]+$') AS source_file,
    * EXCLUDE (filename)
FROM read_csv(
    'data/raw/sample_*/sample_perf_*.txt',
    delim = '|', header = false, quote = '', escape = '',
    strict_mode = true, filename = true,
    columns = {
        'loan_id': 'VARCHAR',                       -- 1
        'period': 'VARCHAR',                        -- 2  reporting month, YYYYMM
        'current_upb': 'VARCHAR',                   -- 3  Current Actual UPB
        'delinquency_status': 'VARCHAR',            -- 4  00, 01, ... RA, XX
        'loan_age': 'VARCHAR',                      -- 5
        'remaining_months': 'VARCHAR',              -- 6
        'defect_settlement_date': 'VARCHAR',        -- 7  YYYYMM
        'modification_flag': 'VARCHAR',             -- 8
        'zero_balance_code': 'VARCHAR',             -- 9
        'zero_balance_date': 'VARCHAR',             -- 10 YYYYMM
        'current_rate': 'VARCHAR',                  -- 11
        'non_interest_upb': 'VARCHAR',              -- 12 deferred UPB
        'ddlpi': 'VARCHAR',                         -- 13 due date of last paid instalment, YYYYMM
        'mi_recoveries': 'VARCHAR',                 -- 14
        'net_sales_proceeds': 'VARCHAR',            -- 15
        'non_mi_recoveries': 'VARCHAR',             -- 16
        'total_expenses': 'VARCHAR',                -- 17
        'legal_costs': 'VARCHAR',                   -- 18
        'maintenance_costs': 'VARCHAR',             -- 19
        'taxes_insurance': 'VARCHAR',               -- 20
        'misc_expenses': 'VARCHAR',                 -- 21
        'actual_loss': 'VARCHAR',                   -- 22
        'cumulative_mod_cost': 'VARCHAR',           -- 23
        'step_rate_indicator': 'VARCHAR',           -- 24
        'payment_deferral': 'VARCHAR',              -- 25
        'eltv': 'VARCHAR',                          -- 26
        'zero_balance_removal_upb': 'VARCHAR',      -- 27
        'delinquent_accrued_interest': 'VARCHAR',   -- 28
        'disaster_delinquency': 'VARCHAR',          -- 29
        'borrower_assistance_plan': 'VARCHAR',      -- 30
        'current_period_mod_cost': 'VARCHAR',       -- 31
        'interest_bearing_upb': 'VARCHAR',          -- 32
        'mi_cancellation': 'VARCHAR',               -- 33
        'servicer_name': 'VARCHAR',                 -- 34
        'bankruptcy_cramdown_costs': 'VARCHAR'      -- 35
    }
);

-- @step 3: line check
-- =============================================================================
-- Reads every file a second time as whole lines (chr(1) never occurs in the
-- files, so each line arrives as one value) and counts the "|" separators on
-- each line. This does not rely on the parser used in steps 1 and 2: the
-- notebook checks that every origination line has 30 separators (31 fields),
-- every performance line 34 (35 fields), and that each file loaded as many
-- rows as it has lines.
-- =============================================================================
CREATE OR REPLACE TABLE raw_line_check AS
SELECT
    regexp_extract(filename, 'sample_[0-9]{4}/[^/]+$') AS source_file,
    COUNT(*) AS lines_read,
    MIN(length(line) - length(replace(line, '|', ''))) AS min_separators,
    MAX(length(line) - length(replace(line, '|', ''))) AS max_separators
FROM read_csv(
    'data/raw/sample_*/sample_*_*.txt',
    delim = chr(1), header = false, quote = '', escape = '',
    filename = true, columns = {'line': 'VARCHAR'}
)
GROUP BY 1
ORDER BY 1;

-- @step 4: date check
-- =============================================================================
-- Every YYYYMM column parsed with an explicit format. try_strptime returns NULL
-- where the text does not match, so failures are counted instead of stopping
-- the query; blanks are not failures (the field is optional). The first and
-- last month of each column are reported for the Phase 1 document.
-- =============================================================================
CREATE OR REPLACE MACRO ym(x) AS CAST(try_strptime(x, '%Y%m') AS DATE);

CREATE OR REPLACE TABLE raw_date_check AS
WITH long_dates AS (
    SELECT source_file, 'first_payment_date' AS column_name, first_payment_date AS value FROM raw_origination
    UNION ALL SELECT source_file, 'maturity_date', maturity_date FROM raw_origination
    UNION ALL SELECT source_file, 'period', period FROM raw_performance
    UNION ALL SELECT source_file, 'defect_settlement_date', defect_settlement_date FROM raw_performance
    UNION ALL SELECT source_file, 'zero_balance_date', zero_balance_date FROM raw_performance
    UNION ALL SELECT source_file, 'ddlpi', ddlpi FROM raw_performance
)
SELECT
    source_file,
    column_name,
    COUNT(value) AS non_blank,
    COUNT(*) FILTER (WHERE value IS NOT NULL AND ym(value) IS NULL) AS failed,
    strftime(MIN(ym(value)), '%Y-%m') AS first_month,
    strftime(MAX(ym(value)), '%Y-%m') AS last_month
FROM long_dates
GROUP BY 1, 2
ORDER BY 1, 2;
