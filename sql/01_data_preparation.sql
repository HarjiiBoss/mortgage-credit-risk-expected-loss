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

-- @step 5: keys and coverage
-- =============================================================================
-- Before any loan-level table is built: is loan_id unique in the origination
-- files, is (loan_id, period) unique in the performance files, and does every
-- loan appear in both? One row per check and vintage; value is a count.
-- The vintage is the year in the file name (sample_YYYY).
-- =============================================================================
CREATE OR REPLACE MACRO ym(x) AS CAST(try_strptime(x, '%Y%m') AS DATE);

CREATE OR REPLACE TABLE check_keys AS
WITH orig AS (
    SELECT substr(source_file, 8, 4) AS vintage, loan_id FROM raw_origination
), perf_loans AS (
    SELECT DISTINCT substr(source_file, 8, 4) AS vintage, loan_id FROM raw_performance
)
SELECT 'duplicate loan_id in origination' AS check_name, vintage,
       COUNT(*) - COUNT(DISTINCT loan_id) AS value
FROM orig GROUP BY vintage
UNION ALL
-- Later steps join on loan_id alone, so it must also be unique across files.
SELECT 'loan_id in more than one origination file', 'all',
       COUNT(*) - COUNT(DISTINCT loan_id)
FROM orig
UNION ALL
SELECT 'duplicate loan_id and period in performance', substr(source_file, 8, 4),
       COUNT(*) - COUNT(DISTINCT (loan_id, period))
FROM raw_performance GROUP BY 2
UNION ALL
-- LEFT JOIN with a filtered count, so a vintage with no missing loans shows 0.
SELECT 'origination loans with no performance rows', o.vintage,
       COUNT(*) FILTER (WHERE p.loan_id IS NULL)
FROM orig o LEFT JOIN perf_loans p ON o.loan_id = p.loan_id AND o.vintage = p.vintage
GROUP BY o.vintage
UNION ALL
SELECT 'performance loans not in origination', p.vintage,
       COUNT(*) FILTER (WHERE o.loan_id IS NULL)
FROM perf_loans p LEFT JOIN orig o ON o.loan_id = p.loan_id AND o.vintage = p.vintage
GROUP BY p.vintage
ORDER BY 1, 2;

-- @step 6: loan-level structural table
-- =============================================================================
-- One row per loan: vintage, First Payment Date, the end of its 24-month window
-- (First Payment Date to 23 months after it, inclusive; Analysis Rules), its
-- first and last reporting months, and the flags the population exclusions use.
-- Only structural fields: no delinquency, default or loss measure.
-- =============================================================================
CREATE OR REPLACE TABLE check_loans AS
WITH perf AS (
    SELECT
        loan_id,
        MIN(ym(period)) AS first_period,
        MAX(ym(period)) AS last_period,
        BOOL_OR(zero_balance_code = '96') AS defect_96
    FROM raw_performance
    GROUP BY loan_id
)
SELECT
    substr(o.source_file, 8, 4) AS vintage,
    o.loan_id,
    ym(o.first_payment_date) AS first_payment,
    CAST(ym(o.first_payment_date) + INTERVAL 23 MONTH AS DATE) AS window_end,
    p.first_period,
    p.last_period,
    COALESCE(p.defect_96, false) AS defect_96,
    o.harp_indicator = 'Y' AS relief_refinance
FROM raw_origination o
LEFT JOIN perf p USING (loan_id);

-- @step 7: structural checks
-- =============================================================================
-- Counts behind A-001 to A-004, the Analysis Rules on windows and exclusions,
-- and the Phase 1 data-quality questions. One row per check and vintage:
-- value is the count, denominator what it is a count of. No default rate.
-- =============================================================================
CREATE OR REPLACE TABLE structural_counts AS
WITH data_end AS (
    SELECT MAX(ym(period)) AS last_month FROM raw_performance
), perf AS (
    SELECT
        p.loan_id,
        l.vintage,
        ym(p.period) AS period,
        p.delinquency_status AS status,
        p.modification_flag,
        p.zero_balance_code,
        ym(p.zero_balance_date) AS zero_balance_date,
        ym(p.ddlpi) AS ddlpi,
        p.borrower_assistance_plan AS plan,
        l.first_payment,
        l.window_end
    FROM raw_performance p
    JOIN check_loans l USING (loan_id)
), status_months AS (
    -- Status as a number where it is one; RA and XX stay NULL here.
    SELECT *, TRY_CAST(status AS INTEGER) AS status_num,
           LAG(TRY_CAST(status AS INTEGER)) OVER w AS prev_status_num,
           LAG(plan) OVER w AS prev_plan,
           LAG(period) OVER w AS prev_period
    FROM perf
    WINDOW w AS (PARTITION BY loan_id ORDER BY period)
), first_mod AS (
    -- First month each loan is reported as modified ("Y"), within its window.
    SELECT loan_id, vintage, MIN(period) AS mod_period
    FROM perf
    WHERE modification_flag = 'Y' AND period BETWEEN first_payment AND window_end
    GROUP BY loan_id, vintage
), mod_prior_90 AS (
    SELECT m.loan_id, m.vintage,
           BOOL_OR(TRY_CAST(p.status AS INTEGER) >= 3 OR p.status = 'RA') AS had_90_before
    FROM first_mod m
    LEFT JOIN perf p ON p.loan_id = m.loan_id AND p.period < m.mod_period
    GROUP BY m.loan_id, m.vintage
)
-- A-002: window not fully observed in the data
SELECT 'window not fully observed (A-002)' AS check_name, vintage,
       COUNT(*) FILTER (WHERE window_end > (SELECT last_month FROM data_end)) AS value,
       COUNT(*) AS denominator, 'loans' AS unit
FROM check_loans GROUP BY vintage
UNION ALL
-- A-003: first reporting month later than First Payment Date
SELECT 'first record after First Payment Date (A-003)', vintage,
       COUNT(*) FILTER (WHERE first_period > first_payment), COUNT(*), 'loans'
FROM check_loans GROUP BY vintage
UNION ALL
-- Analysis Rule: windows reaching March 2020
SELECT 'window reaches March 2020', vintage,
       COUNT(*) FILTER (WHERE window_end >= DATE '2020-03-01'), COUNT(*), 'loans'
FROM check_loans GROUP BY vintage
UNION ALL
-- Population exclusions
SELECT 'Zero Balance Code 96 (excluded)', vintage,
       COUNT(*) FILTER (WHERE defect_96), COUNT(*), 'loans'
FROM check_loans GROUP BY vintage
UNION ALL
SELECT 'Relief Refinance (descriptive only)', vintage,
       COUNT(*) FILTER (WHERE relief_refinance), COUNT(*), 'loans'
FROM check_loans GROUP BY vintage
UNION ALL
-- Status values outside the documented codes (two or three digits, RA, XX)
SELECT 'status value not documented', vintage,
       COUNT(*) FILTER (WHERE NOT regexp_full_match(status, '[0-9]{1,3}|RA|XX')), COUNT(*), 'loan-months'
FROM perf GROUP BY vintage
UNION ALL
-- Months with status XX inside the outcome window
SELECT 'status XX in window', vintage,
       COUNT(*) FILTER (WHERE status = 'XX' AND period BETWEEN first_payment AND window_end),
       COUNT(*) FILTER (WHERE period BETWEEN first_payment AND window_end), 'loan-months'
FROM perf GROUP BY vintage
UNION ALL
-- Reporting months before the First Payment Date (outside every window)
SELECT 'month before First Payment Date', vintage,
       COUNT(*) FILTER (WHERE period < first_payment), COUNT(*), 'loan-months'
FROM perf GROUP BY vintage
UNION ALL
SELECT 'month before First Payment Date with status other than 00', vintage,
       COUNT(*) FILTER (WHERE period < first_payment AND status <> '00'),
       COUNT(*) FILTER (WHERE period < first_payment), 'loan-months'
FROM perf GROUP BY vintage
UNION ALL
-- A-001: consecutive forbearance months, how the status moved
SELECT 'forbearance month pairs, status rose (A-001)', vintage,
       COUNT(*) FILTER (WHERE status_num > prev_status_num),
       COUNT(*), 'month pairs'
FROM status_months
WHERE plan = 'F' AND prev_plan = 'F' AND prev_period = CAST(period - INTERVAL 1 MONTH AS DATE)
  AND status_num IS NOT NULL AND prev_status_num IS NOT NULL
GROUP BY vintage
UNION ALL
SELECT 'forbearance month pairs, status unchanged (A-001)', vintage,
       COUNT(*) FILTER (WHERE status_num = prev_status_num),
       COUNT(*), 'month pairs'
FROM status_months
WHERE plan = 'F' AND prev_plan = 'F' AND prev_period = CAST(period - INTERVAL 1 MONTH AS DATE)
  AND status_num IS NOT NULL AND prev_status_num IS NOT NULL
GROUP BY vintage
UNION ALL
-- DDLPI: how often it is filled, and how often it is after the reporting month
SELECT 'DDLPI filled', vintage, COUNT(ddlpi), COUNT(*), 'loan-months'
FROM perf GROUP BY vintage
UNION ALL
SELECT 'DDLPI after the reporting month', vintage,
       COUNT(*) FILTER (WHERE ddlpi > period), COUNT(ddlpi), 'loan-months'
FROM perf GROUP BY vintage
UNION ALL
-- A-004: loans modified within their window with no 90+ month before it
SELECT 'modified in window with no earlier 90+ month (A-004)', vintage,
       COUNT(*) FILTER (WHERE NOT COALESCE(had_90_before, false)), COUNT(*), 'modified loans'
FROM mod_prior_90 GROUP BY vintage
UNION ALL
-- Zero Balance Effective Date after the last reporting month, and after its own record
SELECT 'Zero Balance Effective Date after the last reporting month', vintage,
       COUNT(*) FILTER (WHERE zero_balance_date > (SELECT last_month FROM data_end)),
       COUNT(*) FILTER (WHERE zero_balance_code IS NOT NULL), 'loans with a zero balance code'
FROM perf GROUP BY vintage
UNION ALL
SELECT 'Zero Balance Effective Date after its own reporting month', vintage,
       COUNT(*) FILTER (WHERE zero_balance_date > period),
       COUNT(*) FILTER (WHERE zero_balance_code IS NOT NULL), 'loans with a zero balance code'
FROM perf GROUP BY vintage
ORDER BY 1, 2;

-- The share each count is of its denominator, as a percentage to one decimal place.
CREATE OR REPLACE TABLE structural_checks AS
SELECT *, ROUND(100.0 * value / NULLIF(denominator, 0), 1) AS share_pct
FROM structural_counts
ORDER BY 1, 2;

-- @step 8: loans whose first record is after their First Payment Date (A-003)
-- =============================================================================
-- For these loans the months between First Payment Date and the first record
-- are not in the data. Counted by how long that gap is, and by whether the loan
-- was current (status 00) in its first reported month.
-- =============================================================================
CREATE OR REPLACE TABLE check_late_first_record AS
WITH late AS (
    SELECT vintage, loan_id, first_period,
           date_diff('month', first_payment, first_period) AS gap_months
    FROM check_loans
    WHERE first_period > first_payment
)
SELECT
    late.vintage,
    CASE WHEN gap_months = 1 THEN '1'
         WHEN gap_months <= 3 THEN '2-3'
         WHEN gap_months <= 6 THEN '4-6'
         ELSE '7 or more' END AS months_after_first_payment,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE p.delinquency_status = '00') AS current_at_first_record
FROM late
JOIN raw_performance p ON p.loan_id = late.loan_id AND ym(p.period) = late.first_period
GROUP BY 1, 2
ORDER BY 1, 2;

-- @step 9: origination profile, numeric fields
-- =============================================================================
-- Every numeric origination field by vintage: blanks, the user guide's
-- "Not Available" code, values that are not numbers, values outside the
-- documented range, and the minimum, median and maximum of the remaining values.
-- Ranges and codes are from the July 2026 user guide; CLTV and LTV use the
-- widest documented range (1-998), since the guide's narrower ranges apply to
-- loans up to 2018 Q1 only. A field with no documented range has NULL bounds.
-- =============================================================================
CREATE OR REPLACE TABLE profile_numeric AS
WITH spec(field, na_code, doc_min, doc_max) AS (
    VALUES
        ('fico',            '9999', 300,  850),
        ('vantage_score_4', '9999', 300,  850),
        ('mi_pct',          '999',  0,    55),
        ('num_units',       '99',   1,    4),
        ('cltv',            '999',  1,    998),
        ('ltv',             '999',  1,    998),
        ('dti',             '999',  0,    65),
        ('num_borrowers',   '99',   1,    NULL),
        ('orig_upb',        NULL,   NULL, NULL),
        ('orig_rate',       NULL,   NULL, NULL),
        ('orig_term',       NULL,   NULL, NULL)
), long_values AS (
    -- One row per loan and field; INCLUDE NULLS keeps blanks so they can be counted.
    SELECT * FROM (
        SELECT substr(source_file, 8, 4) AS vintage, fico, vantage_score_4, mi_pct, num_units,
               cltv, ltv, dti, num_borrowers, orig_upb, orig_rate, orig_term
        FROM raw_origination
    ) UNPIVOT INCLUDE NULLS (value FOR field IN (
        fico, vantage_score_4, mi_pct, num_units, cltv, ltv, dti, num_borrowers, orig_upb, orig_rate, orig_term
    ))
), typed AS (
    SELECT l.vintage, l.field, l.value, s.na_code, s.doc_min, s.doc_max,
           CASE WHEN l.value IS NOT NULL AND l.value IS DISTINCT FROM s.na_code
                THEN TRY_CAST(l.value AS DOUBLE) END AS num
    FROM long_values l JOIN spec s USING (field)
)
SELECT
    vintage,
    field,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE value IS NULL) AS blank,
    COUNT(*) FILTER (WHERE value = na_code) AS na_code_count,
    ANY_VALUE(na_code) AS na_code,
    COUNT(*) FILTER (WHERE value IS NOT NULL AND value IS DISTINCT FROM na_code AND num IS NULL) AS not_numeric,
    COUNT(*) FILTER (WHERE num < doc_min OR num > doc_max) AS outside_documented_range,
    ANY_VALUE(doc_min) AS doc_min,
    ANY_VALUE(doc_max) AS doc_max,
    MIN(num) AS min_value,
    MEDIAN(num) AS median_value,
    MAX(num) AS max_value
FROM typed
GROUP BY vintage, field
ORDER BY field, vintage;

-- @step 10: origination profile, coded and text fields
-- =============================================================================
-- Value counts for the coded fields, blanks shown as "(blank)". Fields with
-- many values (state, postal code, MSA, seller) get a count of distinct values
-- and blanks instead.
-- =============================================================================
CREATE OR REPLACE TABLE profile_categorical AS
WITH long_values AS (
    SELECT * FROM (
        SELECT substr(source_file, 8, 4) AS vintage, first_time_homebuyer, occupancy, channel,
               prepay_penalty, amortization_type, property_type, loan_purpose, super_conforming,
               special_program, harp_indicator, valuation_method, interest_only
        FROM raw_origination
    ) UNPIVOT INCLUDE NULLS (value FOR field IN (
        first_time_homebuyer, occupancy, channel, prepay_penalty, amortization_type, property_type, loan_purpose, super_conforming, special_program, harp_indicator, valuation_method, interest_only
    ))
)
SELECT vintage, field, COALESCE(value, '(blank)') AS value, COUNT(*) AS loans
FROM long_values
GROUP BY ALL
ORDER BY field, value, vintage;

CREATE OR REPLACE TABLE profile_text AS
WITH long_values AS (
    SELECT * FROM (
        SELECT substr(source_file, 8, 4) AS vintage, property_state, postal_code, msa, seller_name
        FROM raw_origination
    ) UNPIVOT INCLUDE NULLS (value FOR field IN (
        property_state, postal_code, msa, seller_name
    ))
)
SELECT vintage, field,
       COUNT(DISTINCT value) AS distinct_values,
       COUNT(*) FILTER (WHERE value IS NULL) AS blank,
       COUNT(*) FILTER (WHERE field = 'postal_code' AND value = '000') AS unknown_code_000
FROM long_values
GROUP BY ALL
ORDER BY field, vintage;

-- @step 11: CLTV below LTV
-- =============================================================================
-- Combined LTV includes every lien, so it cannot be below LTV. Counted where
-- both are numbers and neither is the "Not Available" code.
-- =============================================================================
CREATE OR REPLACE TABLE check_cltv_ltv AS
SELECT substr(source_file, 8, 4) AS vintage,
       COUNT(*) FILTER (WHERE TRY_CAST(cltv AS DOUBLE) < TRY_CAST(ltv AS DOUBLE)) AS cltv_below_ltv,
       COUNT(*) FILTER (WHERE TRY_CAST(cltv AS DOUBLE) IS NOT NULL AND cltv <> '999'
                          AND TRY_CAST(ltv AS DOUBLE) IS NOT NULL AND ltv <> '999') AS both_available
FROM raw_origination
WHERE cltv <> '999' AND ltv <> '999'
GROUP BY 1
ORDER BY 1;

-- @step 12: DTI "Not Available" and LTV or CLTV above 105, by Relief Refinance
-- =============================================================================
-- The user guide gives Relief Refinance (HARP) loans a DTI of 999 and allows
-- them LTV and CLTV from 1 to 998, while other loans up to 2018 Q1 run 6-105
-- (LTV). Counting these values for Relief Refinance and other loans separately
-- shows how many fall in the scorecard population, which excludes Relief
-- Refinance loans (Analysis Rules -> Population exclusions).
-- =============================================================================
CREATE OR REPLACE TABLE check_relief_refinance_values AS
SELECT
    substr(source_file, 8, 4) AS vintage,
    CASE WHEN harp_indicator = 'Y' THEN 'Relief Refinance' ELSE 'Other' END AS loan_group,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE dti = '999') AS dti_not_available,
    COUNT(*) FILTER (WHERE ltv <> '999' AND TRY_CAST(ltv AS DOUBLE) > 105) AS ltv_above_105,
    COUNT(*) FILTER (WHERE cltv <> '999' AND TRY_CAST(cltv AS DOUBLE) > 105) AS cltv_above_105
FROM raw_origination
GROUP BY 1, 2
ORDER BY 1, 2;
