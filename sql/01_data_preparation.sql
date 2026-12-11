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

-- @step 13: clean performance table
-- =============================================================================
-- One row per loan per reporting month from the First Payment Date on, with
-- typed values. Months before the First Payment Date are outside every window
-- and are left out (counted in the reconciliation). month_on_book is 1 in the
-- month of the First Payment Date; in_window marks months 1 to 24.
-- Status stays as text (RA and XX are codes); months_delinquent is its number,
-- NULL for RA and XX. CAST, not TRY_CAST, so an unexpected value stops the step.
-- =============================================================================
CREATE OR REPLACE TABLE clean_performance AS
SELECT
    l.vintage,
    p.loan_id,
    ym(p.period) AS period,
    date_diff('month', l.first_payment, ym(p.period)) + 1 AS month_on_book,
    ym(p.period) <= l.window_end AS in_window,
    p.delinquency_status AS status,
    CASE WHEN p.delinquency_status NOT IN ('RA', 'XX')
         THEN CAST(p.delinquency_status AS INTEGER) END AS months_delinquent,
    -- Forbearance and disaster months rule (Analysis Rules); blanks are "no".
    COALESCE(p.borrower_assistance_plan = 'F', false)
        OR COALESCE(p.disaster_delinquency = 'Y', false) AS forbearance_or_disaster,
    p.modification_flag,
    p.zero_balance_code,
    ym(p.zero_balance_date) AS zero_balance_date,
    CAST(p.current_upb AS DOUBLE) AS current_upb,
    CAST(p.zero_balance_removal_upb AS DOUBLE) AS zero_balance_removal_upb,
    CAST(p.delinquent_accrued_interest AS DOUBLE) AS delinquent_accrued_interest,
    CAST(p.net_sales_proceeds AS DOUBLE) AS net_sales_proceeds,
    CAST(p.mi_recoveries AS DOUBLE) AS mi_recoveries,
    CAST(p.non_mi_recoveries AS DOUBLE) AS non_mi_recoveries,
    CAST(p.total_expenses AS DOUBLE) AS total_expenses,
    CAST(p.actual_loss AS DOUBLE) AS actual_loss,
    CAST(p.cumulative_mod_cost AS DOUBLE) AS cumulative_mod_cost
FROM raw_performance p
JOIN check_loans l USING (loan_id)
WHERE ym(p.period) >= l.first_payment;

-- @step 14: loan outcomes
-- =============================================================================
-- Default, EAD and loss per loan, from PROJECT_INFO.md -> Analysis Rules:
--   (a) status 03 or more (90+ days) in a month not flagged for forbearance or
--       disaster;
--   (b) status RA (REO acquisition);
--   (c) termination with Zero Balance Code 02, 03, 09 or 15, dated by the
--       reporting month of the record that carries the code.
-- The default month is the first window month meeting any of them. EAD is the
-- current UPB in that month; the Zero Balance Removal UPB when that month is the
-- termination; and the previous month's current UPB when the default month's
-- balance is reported as 0 (Analysis Rules revision 1.2). A default is resolved when the loan's last record carries
-- code 02, 03, 09 or 15 with Actual Loss filled, or code 01 (paid off after
-- defaulting, loss 0); resolution is followed to the end of the data.
-- =============================================================================
CREATE OR REPLACE TABLE loan_outcomes AS
WITH all_months AS (
    -- The previous month's balance is taken before the window filter, so month 1 can use it too.
    SELECT *,
           LAG(current_upb) OVER w AS previous_upb,
           LAG(period) OVER w AS previous_period
    FROM clean_performance
    WINDOW w AS (PARTITION BY loan_id ORDER BY period)
), month_flags AS (
    SELECT
        loan_id, period, current_upb, zero_balance_removal_upb,
        -- Only the calendar month just before counts as "the month before".
        CASE WHEN previous_period = CAST(period - INTERVAL 1 MONTH AS DATE) THEN previous_upb END AS previous_upb,
        COALESCE(months_delinquent >= 3 AND NOT forbearance_or_disaster, false) AS cond_a,
        status = 'RA' AS cond_b,
        COALESCE(zero_balance_code IN ('02', '03', '09', '15'), false) AS cond_c
    FROM all_months
    WHERE in_window
), first_default AS (
    -- One row per defaulted loan: its first default month and what met the rule then.
    SELECT * FROM month_flags
    WHERE cond_a OR cond_b OR cond_c
    QUALIFY row_number() OVER (PARTITION BY loan_id ORDER BY period) = 1
), last_record AS (
    SELECT loan_id, period AS final_month, zero_balance_code AS final_code, actual_loss AS final_actual_loss
    FROM clean_performance
    QUALIFY row_number() OVER (PARTITION BY loan_id ORDER BY period DESC) = 1
)
SELECT
    l.loan_id,
    d.loan_id IS NOT NULL AS defaulted,
    d.period AS default_month,
    -- Which conditions were met in the default month, e.g. "a", "c" or "a+c".
    CASE WHEN d.loan_id IS NOT NULL THEN
        concat_ws('+', CASE WHEN d.cond_a THEN 'a' END, CASE WHEN d.cond_b THEN 'b' END,
                       CASE WHEN d.cond_c THEN 'c' END) END AS default_condition,
    CASE WHEN d.cond_c THEN d.zero_balance_removal_upb
         WHEN d.current_upb = 0 THEN d.previous_upb
         ELSE d.current_upb END AS ead,
    r.final_month,
    r.final_code,
    -- COALESCE: a loan still active at the end of the data has no final code, so it is unresolved.
    d.loan_id IS NOT NULL AND COALESCE(
        (r.final_code IN ('02', '03', '09', '15') AND r.final_actual_loss IS NOT NULL)
        OR r.final_code = '01', false) AS resolved,
    CASE WHEN d.loan_id IS NULL THEN NULL
         WHEN r.final_code = '01' THEN 0.0
         WHEN r.final_code IN ('02', '03', '09', '15') THEN r.final_actual_loss END AS loss
FROM check_loans l
LEFT JOIN first_default d USING (loan_id)
LEFT JOIN last_record r USING (loan_id);

-- @step 15: clean loan table
-- =============================================================================
-- One row per loan: typed origination fields with "Not available" flags and
-- named categories (docs/cleaning_log.md), the descriptive bands (Analysis Rules
-- -> Descriptive bands), exclusion flags, the sample each loan belongs to, and
-- its outcome. No raw row is dropped: exclusions are flags.
-- =============================================================================
CREATE OR REPLACE TABLE clean_loans AS
WITH typed AS (
    SELECT
        l.vintage,
        o.loan_id,
        substr(o.loan_id, 5, 1) AS origination_quarter,   -- loan_id is PYYQnXXXXXXX
        l.first_payment,
        l.window_end,
        CASE WHEN o.fico <> '9999' THEN CAST(o.fico AS INTEGER) END AS credit_score,
        o.fico = '9999' AS credit_score_na,
        CASE WHEN o.ltv <> '999' THEN CAST(o.ltv AS INTEGER) END AS ltv,
        o.ltv = '999' AS ltv_na,
        CASE WHEN o.cltv <> '999' THEN CAST(o.cltv AS INTEGER) END AS cltv,
        o.cltv = '999' AS cltv_na,
        CASE WHEN o.dti <> '999' THEN CAST(o.dti AS INTEGER) END AS dti,
        o.dti = '999' AS dti_na,
        CAST(o.mi_pct AS INTEGER) AS mi_pct,
        CAST(o.num_units AS INTEGER) AS num_units,
        CASE WHEN o.num_borrowers <> '99' THEN CAST(o.num_borrowers AS INTEGER) END AS num_borrowers,
        o.num_borrowers = '99' AS num_borrowers_na,
        CAST(o.orig_upb AS DOUBLE) AS orig_upb,
        CAST(o.orig_rate AS DOUBLE) AS orig_rate,
        CAST(o.orig_term AS INTEGER) AS orig_term,
        CASE WHEN o.first_time_homebuyer = '9' THEN 'Not available' ELSE o.first_time_homebuyer END AS first_time_homebuyer,
        o.occupancy,
        o.channel,
        o.property_type,
        o.loan_purpose,
        o.property_state,
        CASE WHEN o.postal_code = '000' THEN 'Unknown' ELSE o.postal_code END AS postal_code,
        COALESCE(o.msa, 'Not in an MSA or unknown') AS msa,
        COALESCE(o.special_program, 'None or not disclosed') AS special_program,
        o.super_conforming,
        o.seller_name,
        l.defect_96,
        l.relief_refinance,
        -- Development and out-of-time samples rule: windows reaching March 2020 are left out.
        l.vintage IN ('2016', '2017') AND l.window_end >= DATE '2020-03-01' AS pandemic_window
    FROM raw_origination o
    JOIN check_loans l USING (loan_id)
), with_outcome AS (
    SELECT t.*, x.defaulted, x.default_month, x.default_condition, x.ead,
           x.final_month, x.final_code, x.resolved, x.loss,
           CASE WHEN x.resolved AND x.ead > 0 THEN x.loss / x.ead END AS lgd,
           NOT (t.defect_96 OR t.relief_refinance OR t.pandemic_window) AS model_eligible
    FROM typed t
    JOIN loan_outcomes x USING (loan_id)
), fallback AS (
    -- Minimum-defaults fallback (Analysis Rules): fewer than 300 eligible 2016 defaults.
    SELECT COUNT(*) FILTER (WHERE vintage = '2016' AND model_eligible AND defaulted) < 300 AS applied
    FROM with_outcome
)
SELECT
    w.*,
    CASE
        WHEN w.defect_96 THEN 'excluded'
        WHEN NOT w.model_eligible OR w.vintage NOT IN ('2016', '2017') THEN 'descriptive only'
        WHEN NOT (SELECT applied FROM fallback) THEN
            CASE w.vintage WHEN '2016' THEN 'development' ELSE 'out-of-time' END
        WHEN w.vintage = '2016' OR w.origination_quarter IN ('1', '2') THEN 'development'
        ELSE 'out-of-time'
    END AS sample,
    CASE WHEN w.credit_score IS NULL THEN 'Not available'
         WHEN w.credit_score < 620 THEN 'below 620'
         WHEN w.credit_score < 660 THEN '620-659'
         WHEN w.credit_score < 700 THEN '660-699'
         WHEN w.credit_score < 740 THEN '700-739'
         WHEN w.credit_score < 780 THEN '740-779'
         ELSE '780 and above' END AS credit_score_band,
    CASE WHEN w.ltv IS NULL THEN 'Not available'
         WHEN w.ltv <= 60 THEN 'up to 60' WHEN w.ltv <= 70 THEN '61-70'
         WHEN w.ltv <= 80 THEN '71-80' WHEN w.ltv <= 90 THEN '81-90'
         WHEN w.ltv <= 95 THEN '91-95' ELSE 'above 95' END AS ltv_band,
    CASE WHEN w.cltv IS NULL THEN 'Not available'
         WHEN w.cltv <= 60 THEN 'up to 60' WHEN w.cltv <= 70 THEN '61-70'
         WHEN w.cltv <= 80 THEN '71-80' WHEN w.cltv <= 90 THEN '81-90'
         WHEN w.cltv <= 95 THEN '91-95' ELSE 'above 95' END AS cltv_band,
    CASE WHEN w.dti IS NULL THEN 'Not available'
         WHEN w.dti <= 20 THEN 'up to 20' WHEN w.dti <= 30 THEN '21-30'
         WHEN w.dti <= 36 THEN '31-36' WHEN w.dti <= 43 THEN '37-43'
         WHEN w.dti <= 50 THEN '44-50' ELSE 'above 50' END AS dti_band,
    CASE WHEN w.orig_upb < 100000 THEN 'below 100,000'
         WHEN w.orig_upb < 200000 THEN '100,000-199,999'
         WHEN w.orig_upb < 300000 THEN '200,000-299,999'
         WHEN w.orig_upb < 400000 THEN '300,000-399,999'
         ELSE '400,000 and above' END AS loan_amount_band,
    CASE WHEN w.num_units = 1 THEN '1' ELSE '2-4' END AS units_band,
    CASE WHEN w.num_borrowers IS NULL THEN 'Not available'
         WHEN w.num_borrowers = 1 THEN '1' ELSE '2 or more' END AS borrowers_band,
    CASE WHEN w.mi_pct = 0 THEN 'none' ELSE 'any' END AS mortgage_insurance
FROM with_outcome w;

-- @step 16: clean-layer checks
-- =============================================================================
-- Raw-to-clean reconciliation and checks that the outcome was built as the
-- rules say. Counts only; the default rates themselves are Phase 2.
-- =============================================================================
CREATE OR REPLACE TABLE clean_reconciliation AS
SELECT r.vintage, r.raw_loans, c.clean_loans, r.raw_orig_upb, c.clean_orig_upb,
       pr.raw_loan_months, pr.months_before_first_payment, cp.clean_loan_months
FROM (SELECT substr(source_file, 8, 4) AS vintage, COUNT(*) AS raw_loans,
             SUM(CAST(orig_upb AS DOUBLE)) AS raw_orig_upb
      FROM raw_origination GROUP BY 1) r
JOIN (SELECT vintage, COUNT(*) AS clean_loans, SUM(orig_upb) AS clean_orig_upb
      FROM clean_loans GROUP BY 1) c USING (vintage)
JOIN (SELECT l.vintage, COUNT(*) AS raw_loan_months,
             COUNT(*) FILTER (WHERE ym(p.period) < l.first_payment) AS months_before_first_payment
      FROM raw_performance p JOIN check_loans l USING (loan_id) GROUP BY 1) pr USING (vintage)
JOIN (SELECT vintage, COUNT(*) AS clean_loan_months FROM clean_performance GROUP BY 1) cp USING (vintage)
ORDER BY vintage;

CREATE OR REPLACE TABLE default_construction AS
SELECT
    vintage,
    COALESCE(default_condition, 'not defaulted') AS default_condition,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE defaulted AND (default_month < first_payment OR default_month > window_end)) AS default_month_outside_window,
    COUNT(*) FILTER (WHERE defaulted AND (ead IS NULL OR ead <= 0)) AS ead_missing_or_zero,
    COUNT(*) FILTER (WHERE resolved) AS resolved,
    COUNT(*) FILTER (WHERE lgd < 0) AS lgd_below_0,
    COUNT(*) FILTER (WHERE lgd > 1) AS lgd_above_1
FROM clean_loans
GROUP BY ALL
ORDER BY vintage, default_condition;

CREATE OR REPLACE TABLE sample_counts AS
SELECT vintage, sample, COUNT(*) AS loans
FROM clean_loans
GROUP BY ALL
ORDER BY vintage, sample;

-- @step 17: follow-up checks on the clean layer
-- =============================================================================
-- (1) The minimum-defaults fallback: eligible 2016 defaults and whether the
--     fallback applied (Analysis Rules -> Development and out-of-time samples).
-- (2) Defaults whose EAD is blank or 0: whether the balance is blank or 0 in the
--     default month, and whether an earlier month of the loan has a positive
--     balance. Counts only, by vintage.
-- =============================================================================
CREATE OR REPLACE TABLE check_fallback AS
SELECT
    COUNT(*) FILTER (WHERE vintage = '2016' AND model_eligible AND defaulted) AS eligible_2016_defaults,
    COUNT(*) FILTER (WHERE vintage = '2016' AND model_eligible AND defaulted) < 300 AS fallback_applied
FROM clean_loans;

CREATE OR REPLACE TABLE check_ead AS
WITH no_ead AS (
    SELECT vintage, loan_id, default_month, ead
    FROM clean_loans
    WHERE defaulted AND (ead IS NULL OR ead <= 0)
), earlier AS (
    -- The last positive balance before the default month, and the month it was reported.
    SELECT n.loan_id,
           arg_max(p.current_upb, p.period) FILTER (WHERE p.current_upb > 0) AS last_positive_upb,
           max(p.period) FILTER (WHERE p.current_upb > 0) AS last_positive_month
    FROM no_ead n
    JOIN clean_performance p ON p.loan_id = n.loan_id AND p.period < n.default_month
    GROUP BY n.loan_id
)
SELECT
    n.vintage,
    COUNT(*) AS defaults_without_ead,
    COUNT(*) FILTER (WHERE n.ead IS NULL) AS balance_blank,
    COUNT(*) FILTER (WHERE n.ead = 0) AS balance_zero,
    COUNT(e.last_positive_upb) AS earlier_positive_balance,
    COUNT(*) FILTER (WHERE date_diff('month', e.last_positive_month, n.default_month) = 1) AS positive_balance_previous_month
FROM no_ead n
LEFT JOIN earlier e USING (loan_id)
GROUP BY n.vintage
ORDER BY n.vintage;

-- @step 18: development sample profile (no outcome)
-- =============================================================================
-- Distributions of the origination fields in the development sample only, so
-- what is learned here is learned from the data the score is built on. No
-- default flag, default month, EAD, loss or LGD is read in this step.
-- =============================================================================
-- One row per development loan and numeric field; empty values are the "Not available" codes.
CREATE OR REPLACE TABLE dev_numeric_long AS
SELECT * FROM (
    SELECT credit_score, ltv, cltv, dti, orig_upb, orig_rate, orig_term, mi_pct, num_units, num_borrowers
    FROM clean_loans
    WHERE sample = 'development'
) UNPIVOT INCLUDE NULLS (value FOR field IN (
    credit_score, ltv, cltv, dti, orig_upb, orig_rate, orig_term, mi_pct, num_units, num_borrowers
));

CREATE OR REPLACE TABLE dev_profile_numeric AS
SELECT
    field,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE value IS NULL) AS not_available,
    MIN(value) AS min_value,
    quantile_cont(value, 0.25) AS p25,
    MEDIAN(value) AS median_value,
    quantile_cont(value, 0.75) AS p75,
    MAX(value) AS max_value
FROM dev_numeric_long
GROUP BY field
ORDER BY field;

-- Loans per category of every band and coded field in the development sample.
CREATE OR REPLACE TABLE dev_profile_categories AS
SELECT field, category, COUNT(*) AS loans
FROM (
    SELECT credit_score_band, ltv_band, cltv_band, dti_band, loan_amount_band, units_band,
           borrowers_band, mortgage_insurance, first_time_homebuyer, occupancy, channel,
           property_type, loan_purpose, special_program, super_conforming,
           CASE WHEN msa = 'Not in an MSA or unknown' THEN msa ELSE 'In an MSA' END AS msa_group
    FROM clean_loans
    WHERE sample = 'development'
) UNPIVOT (category FOR field IN (
    credit_score_band, ltv_band, cltv_band, dti_band, loan_amount_band, units_band,
    borrowers_band, mortgage_insurance, first_time_homebuyer, occupancy, channel,
    property_type, loan_purpose, special_program, super_conforming, msa_group
))
GROUP BY ALL
ORDER BY field, category;

-- Pearson correlations between the numeric fields in the development sample,
-- on loans where both values are available. Pairs that move together closely
-- (LTV and CLTV, for example) matter when predictors are chosen in Phase 3.
CREATE OR REPLACE TABLE dev_correlations AS
WITH dev AS (
    SELECT credit_score, ltv, cltv, dti, orig_upb, orig_rate, orig_term, mi_pct
    FROM clean_loans WHERE sample = 'development'
)
SELECT 'credit_score' AS field_1, 'ltv' AS field_2, corr(credit_score, ltv) AS correlation FROM dev
UNION ALL SELECT 'credit_score', 'dti', corr(credit_score, dti) FROM dev
UNION ALL SELECT 'credit_score', 'orig_rate', corr(credit_score, orig_rate) FROM dev
UNION ALL SELECT 'ltv', 'cltv', corr(ltv, cltv) FROM dev
UNION ALL SELECT 'ltv', 'mi_pct', corr(ltv, mi_pct) FROM dev
UNION ALL SELECT 'ltv', 'dti', corr(ltv, dti) FROM dev
UNION ALL SELECT 'ltv', 'orig_rate', corr(ltv, orig_rate) FROM dev
UNION ALL SELECT 'dti', 'orig_rate', corr(dti, orig_rate) FROM dev
UNION ALL SELECT 'orig_upb', 'orig_rate', corr(orig_upb, orig_rate) FROM dev
UNION ALL SELECT 'orig_term', 'orig_rate', corr(orig_term, orig_rate) FROM dev;

-- @step 19: personal-data check
-- =============================================================================
-- Confirms from the files what the user guide says: no field identifies a
-- borrower. Postal codes have three characters; loan_id has the documented
-- form (product letter, two-digit year, Q, quarter, seven assigned digits);
-- the free-text fields (seller and servicer names) hold no "@", web address
-- or run of seven or more digits. Each value is a count of rows that fail.
-- =============================================================================
CREATE OR REPLACE TABLE check_pii AS
SELECT 'postal code not three characters' AS check_name,
       COUNT(*) FILTER (WHERE length(postal_code) <> 3) AS failing_rows, COUNT(*) AS rows_checked
FROM raw_origination
UNION ALL
SELECT 'loan_id not in the documented PYYQnXXXXXXX form',
       COUNT(*) FILTER (WHERE NOT regexp_full_match(loan_id, '[A-Z][0-9]{2}Q[1-4][0-9]{7}')), COUNT(*)
FROM raw_origination
UNION ALL
SELECT 'seller name with @, a web address or 7+ digits',
       COUNT(*) FILTER (WHERE regexp_matches(seller_name, '@|https?://|www\.|[0-9]{7,}')), COUNT(*)
FROM raw_origination
UNION ALL
SELECT 'servicer name with @, a web address or 7+ digits',
       COUNT(*) FILTER (WHERE regexp_matches(servicer_name, '@|https?://|www\.|[0-9]{7,}')), COUNT(*)
FROM raw_performance;
