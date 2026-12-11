# Phase 1 — Data Loading, Cleaning & Exploration

# Phase Objective

Load the 14 sample files without changing them, check that they are the documented files in the documented shape, test the assumptions behind the Analysis Rules, and build a clean loan-level layer for Phase 2. No business conclusion is drawn in this phase.

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Complete |
| Started | 2026-12-11 |
| Completed | 2026-12-11 |
| Owner | Taofeek Salami |
| Last Updated | 2026-12-11 |

---

# Data Acquisition

| Dataset | Source | Owner | Extraction Date | Refresh Frequency | Notes |
|----------|--------|-------|-----------------|-------------------|------|
| Freddie Mac Single-Family Loan-Level Dataset, sample files 2006–2008 and 2016–2019 | [Freddie Mac](https://www.freddiemac.com/research/datasets/sf-loanlevel-dataset), July 2026 file layout | Freddie Mac | 29 October 2026 | Updated with each release; this project uses the copy downloaded on 29 October 2026 | Pipe-delimited text, no header row; one origination file and one monthly performance file per vintage |

## Provenance

| File | Licence | Original Publisher | SHA-256 Checksum | Download Date | Row Count |
|------|---------|--------------------|------------------|---------------|-----------|
| `sample_2006/sample_orig_2006.txt`, `sample_perf_2006.txt` | Freddie Mac dataset terms | Freddie Mac | Matches `data/raw/SHA256SUMS.txt` | 29 October 2026 | 50,000; 3,206,738 |
| `sample_2007/sample_orig_2007.txt`, `sample_perf_2007.txt` | Freddie Mac dataset terms | Freddie Mac | Matches `data/raw/SHA256SUMS.txt` | 29 October 2026 | 50,000; 3,015,985 |
| `sample_2008/sample_orig_2008.txt`, `sample_perf_2008.txt` | Freddie Mac dataset terms | Freddie Mac | Matches `data/raw/SHA256SUMS.txt` | 29 October 2026 | 50,000; 2,459,814 |
| `sample_2016/sample_orig_2016.txt`, `sample_perf_2016.txt` | Freddie Mac dataset terms | Freddie Mac | Matches `data/raw/SHA256SUMS.txt` | 29 October 2026 | 50,000; 3,421,458 |
| `sample_2017/sample_orig_2017.txt`, `sample_perf_2017.txt` | Freddie Mac dataset terms | Freddie Mac | Matches `data/raw/SHA256SUMS.txt` | 29 October 2026 | 50,000; 2,837,053 |
| `sample_2018/sample_orig_2018.txt`, `sample_perf_2018.txt` | Freddie Mac dataset terms | Freddie Mac | Matches `data/raw/SHA256SUMS.txt` | 29 October 2026 | 50,000; 2,089,132 |
| `sample_2019/sample_orig_2019.txt`, `sample_perf_2019.txt` | Freddie Mac dataset terms | Freddie Mac | Matches `data/raw/SHA256SUMS.txt` | 29 October 2026 | 50,000; 1,977,122 |

Checksums are checked by `notebooks/01_data_loading.ipynb`, which stops on any difference (checked 11 December 2026). Row counts are origination rows; performance rows, from `outputs/raw_row_counts.csv`.

---

# Dataset Overview

Each vintage file holds a random sample of 50,000 loans that Freddie Mac acquired, with one row per loan of the details known at origination. Its performance file holds one row per loan per reporting month, from acquisition until the loan leaves the data, with the balance, delinquency status, workout flags and, for credit-event terminations, the loss components. The origination fields are the candidate predictors for the scorecard; the performance fields give the default, EAD and LGD defined in PROJECT_INFO.md → Analysis Rules. The raw layer keeps every value as text (`raw_origination`, `raw_performance` in `data/processed/freddie_sflld.duckdb`).

---

# Initial Data Profiling

| Item | Value |
|------|-------|
| Row Count | 50,000 loans per vintage file; 1,977,122 to 3,421,458 loan-months per performance file (`outputs/raw_row_counts.csv`) |
| Column Count | 31 origination fields and 35 performance fields, as documented, plus `source_file` |
| Observation Unit | Loan (origination); loan-month (performance) |
| Time Coverage | Reporting months 2006-01 to 2026-06; First Payment Dates 2006-02 to 2021-06 (`outputs/raw_date_check.csv`) |
| Target Variable | Default within the 24-month outcome window (PROJECT_INFO.md → Analysis Rules); built in the clean layer, not in the raw data |
| Primary Identifier | `loan_id` (origination); `loan_id` and `period` (performance) |

---

# Variable Summary

| Variable Group | Description |
|---------------|-------------|
| Borrower | Credit score, DTI, number of borrowers, first-time homebuyer; known at origination |
| Loan | Original balance, rate, term, LTV, CLTV, mortgage insurance %, purpose, channel, seller, special program, super-conforming flag; known at origination |
| Property | Property type, units, occupancy, state, three-digit postal code, MSA; known at origination |
| Monthly performance | Balance, delinquency status, loan age, modification and workout flags, forbearance and disaster flags, Estimated LTV, current rate, servicer; recorded after origination |
| Termination and loss | Zero Balance Code and date, removal balance, accrued interest, sale proceeds, recoveries, expenses, Actual Loss, modification costs; recorded at the loan's end |
| Clean-layer outcome | Default flag, month and condition, EAD, resolved, loss, LGD, sample (`clean_loans`) |

---

# Data Quality Assessment

Evaluate data quality before making any changes.

## Missing Values

No origination field has blanks except MSA and special program, whose blanks have documented meanings (see Inconsistent Categories). Missing values arrive as the user guide's "Not Available" codes: DTI 999 for 31 to 2,528 loans per vintage, credit score 9999 for 0 to 46, and LTV, CLTV, borrowers and first-time buyer for 0 to 23 (`outputs/profile_numeric.csv`, `outputs/profile_categorical.csv`). In 2016–2019 the DTI code falls almost entirely on Relief Refinance loans: 2,525 of 2,528 in 2016, 1,804 of 1,806 in 2017, 511 of 513 in 2018 and 30 of 31 in 2019, leaving 1 to 3 per vintage in the scorecard population; in 2006–2008, which have no Relief Refinance loans, 1,026 to 1,124 per vintage (`outputs/relief_refinance_values.csv`). VantageScore 4.0 is "Not Available" for every loan. Each code becomes its own "Not available" category with a flag, never imputed (`docs/cleaning_log.md`).

---

## Duplicate Records

`loan_id` is unique within each origination file and across all seven, `loan_id` and `period` never repeat in the performance files, and every loan appears in both its origination and its performance file (`outputs/key_checks.csv`; the notebook stops on any repeated key).

---

## Invalid Values

Every delinquency status is a documented code (two or three digits, RA or XX). No month inside any outcome window has status XX, so the XX part of the outcome-window rule does not apply (`outputs/structural_checks.csv`). The origination fields' coded values are reviewed with missing values.

---

## Outliers

No value lies outside the user guide's documented range in any field, no value expected to be numeric is non-numeric, and no CLTV is below its LTV (`outputs/profile_numeric.csv`, `outputs/cltv_below_ltv.csv`). Original terms run from 60 to 480 months in 2006–2008 and 96 to 360 months in 2016–2019, and original balances from $9,000 to $1,397,000; these are kept as recorded.

---

## Inconsistent Categories

- MSA is blank for 4,574 to 11,356 loans per vintage; the user guide defines a blank as not in an MSA or unknown, so it becomes that category.
- Special program is blank for every 2006–2008 loan and 44,331 to 48,942 per vintage in 2016–2019; it is disclosed only for loans funded on or after 1 March 2015, so a blank means "None or not disclosed".
- Channel T (third party, not specified) appears only in 2006–2008 (29,538, 26,720 and 9,506 loans) and not from 2016, so channel categories are not comparable across eras.
- LTV and CLTV above 105 occur in 2016–2018 only among Relief Refinance loans (LTV: 148, 90 and 24 loans), within the range the user guide allows them; CLTV above 105 also occurs for 4, 1 and 1 other loans in 2006–2008, within the 6–200 range documented for those years.
- Amortization type (FRM), interest-only (N) and, in 2016–2019, prepayment penalty (N) have one value; valuation method is "Not Available" for every loan up to 2016. These five fields and VantageScore are left out of the analysis (`docs/cleaning_log.md` → Variables Removed).

---

## Timestamp Integrity

Every value of the six YYYYMM fields parses with the format `%Y%m` (0 failures; `outputs/raw_date_check.csv`). Points found:

- First Payment Dates run past the origination year (to 2020-10 in the 2016 file and 2020-05 in the 2017 file); for modified, converted and construction-to-permanent loans the user guide resets the date to that event. Windows reaching March 2020: 5 loans from 2016 and 80 from 2017, left out of the development and out-of-time samples (Analysis Rules, revision 1.1).
- Reporting months before the First Payment Date: 41,460 to 45,926 per vintage, outside every window; all but 0 to 35 per vintage are coded 00.
- The Zero Balance Effective Date is later than its record's reporting month for 21 to 67 loans per vintage, and later than the last reporting month (2026-06) for 0 to 9; a termination is dated by its record's reporting month (Analysis Rules, revision 1.1).
- The Due Date of Last Paid Installment is filled on 5,632 to 38,472 loan-months per vintage and falls after the reporting month on 130 to 1,459 of them; no rule uses it.

---

## Potential Data Leakage

The score may use only fields known when the loan is originated (Analysis Rules → Observation point and outcome window). Fields that fail that test, and are never predictors:

- Every monthly performance field: balances, delinquency status, loan age, remaining months, modification and step-rate flags, payment deferral, forbearance and disaster flags, Estimated LTV, current rate, servicer name, and all zero-balance and loss fields.
- The outcome fields built from them in the clean layer: default flag, default month and condition, EAD, final record, resolved, loss and LGD.
- First Payment Date and Maturity Date: the user guide resets the First Payment Date to the modification, conversion or construction-to-permanent date for those loans, so both can carry information from after origination. They define the outcome window and are not predictors.
- Sample and exclusion flags (`sample`, `pandemic_window`, `defect_96`): they describe how the data is split, not the borrower. Relief Refinance loans are outside the scorecard population, so `relief_refinance` and the Pre-HARP loan number do not enter the score either.

---

## Other Data Quality Issues

1,253 to 4,173 loans per vintage are first reported after their First Payment Date, so their earlier months are not in the data; all but 0 to 9 per vintage were current at their first record (A-003, `outputs/late_first_record.csv`). 63 to 516 loans per vintage end with Zero Balance Code 96 and are excluded; 2,525, 1,804, 511 and 30 Relief Refinance loans in the 2016–2019 vintages (none in 2006–2008) are kept for description only (Analysis Rules → Population exclusions).

---

# Cleaning Decisions

Summarize the major cleaning activities performed during this phase.

| Activity | Reason | Related Documentation |
|----------|--------|-----------------------|
| Six no-information fields left out of every analysis | One value, or "Not Available", for (almost) every loan | Cleaning Log, 2026-12-11 |
| "Not Available" codes kept as flags and their own category | Credit Risk module | Cleaning Log, 2026-12-11 |
| Documented blanks and codes named as categories | Keep the user guide's meaning | Cleaning Log, 2026-12-11 |
| Clean layer built: `clean_performance`, `loan_outcomes`, `clean_loans` | Apply every Analysis Rule in one place; exclusions as flags | Cleaning Log, 2026-12-11 |
| EAD from the previous month where the default month's balance is 0 | 129 defaults; Analysis Rules revision 1.2 | Cleaning Log, 2026-12-11 |
| Minimum-defaults fallback applied | 213 eligible 2016 defaults, below 300 | Cleaning Log, 2026-12-11 |

---

# Raw-to-Clean Reconciliation

<!-- Every difference must be explained by a logged cleaning decision (Playbook Phase 1 → Reconcile Raw and Clean). -->

| Check | Raw | Clean | Difference | Explained by |
|-------|-----|-------|------------|--------------|
| Row count (loans) | 50,000 per vintage | 50,000 per vintage | 0 | — |
| Row count (loan-months) | 1,977,122 to 3,421,458 per vintage | 1,931,355 to 3,377,258 per vintage | 41,460 to 45,926 per vintage | Months before the First Payment Date, left out (Cleaning Log) |
| Distinct keys | `loan_id` unique; `loan_id` and `period` unique | Same | 0 | — |
| Category counts | Coded values as in `outputs/profile_categorical.csv` | Same counts under the named categories | 0 | Category Standardization (Cleaning Log) |
| Numeric column totals | Original UPB per vintage | Equal to the cent | 0 | — (`outputs/clean_reconciliation.csv`) |
| Values that failed type conversion | — | 0 | 0 | Casts stop the build on any failure; it completed |
| Date range (earliest – latest) | Reporting months 2006-01 to 2026-06 | From each loan's First Payment Date to 2026-06 | Months before the First Payment Date | As above |

Date format or locale set at import: YYYYMM text parsed with the explicit format `%Y%m`; no locale applies.

Dates checked against an ordered key (invoice or ID numbers): not applicable; loan-months are keyed by the reporting month itself, and (`loan_id`, `period`) is unique.

---

# Supporting Documentation Updated

- [x] Data Dictionary
- [x] Cleaning Log
- [x] Assumption Register
- [x] Project Glossary

---

# Exploratory Data Analysis (EDA)

## Univariate Analysis

Development sample, 71,117 loans (`outputs/dev_profile_numeric.csv`, `outputs/dev_profile_categories.csv`):

- Credit score runs from 600 to 834 with a median of 757; 31.7% of loans are 780 and above, and 38 loans are below 620.
- LTV has a median of 79 and a maximum of 100; 40.1% of loans are in the 71–80 band and 1.8% above 95. CLTV reaches 105.
- DTI runs from 1 to 50 with a median of 36; 28.0% of loans are in the 37–43 band.
- Original rate runs from 2.25% to 6.0% (median 3.875%); 72.9% of loans have no mortgage insurance.
- Most loans are 360-month terms (the 25th percentile is 360), single-unit (97.7%) and owner-occupied (88.4%).
- "Not available" values are rare in this sample: 4 credit scores, 3 DTIs and 2 first-time-buyer flags.

---

## Bivariate Analysis

Pearson correlations between origination fields in the development sample (`outputs/dev_correlations.csv`); no outcome is involved:

- LTV and CLTV: 0.986. They carry almost the same information.
- LTV and mortgage insurance %: 0.648; term and rate: 0.581.
- Credit score and rate: −0.256; credit score and DTI: −0.164; LTV and rate: 0.228.
- Balance and rate: −0.015.

---

## Multivariate Analysis (if applicable)

Not carried out in Phase 1; relationships between predictors are handled when predictors are chosen in Phase 3.

-

-

---

# Initial Observations

- Some bands are small in the development sample: credit score below 620 (38 loans), co-operative (121) and manufactured housing (206) property types, and the "Not available" categories; they fall under the minimum segment size rule.
- LTV and CLTV are nearly interchangeable in the development sample (correlation 0.986).
- Channel T and special-program disclosure exist only in some vintages, so those categories are not comparable across eras.
- DTI reaches 65 in 2006–2008 and 50 in 2016–2019 (`outputs/profile_numeric.csv`).

---

# Initial Hypotheses

None added from the data. The expected order of default rates across bands was fixed before any data was read (PROJECT_INFO.md → Analysis Rules → Descriptive bands) and is checked in Phase 2.

---

# Data Risks

- Loan-level LGD falls below 0 or above 1 for some resolved defaults (above 1 for 47, 111 and 105 loans in 2006–2008); whether to cap it is part of the Phase 3 LGD method.
- The development sample is 2016 and 2017 Q1–Q2: 213 eligible 2016 defaults, below 300, triggered the minimum-defaults fallback.
- Loans first reported long after their First Payment Date have unobserved early months (A-003, Partially Validated).

---

# Related Documentation

- Project Information
- Data Dictionary
- Cleaning Log
- Assumption Register
- Project Glossary

---

# Methods Explained

### Raw layer as text, with an independent line check

- **Decision:** the 14 files are loaded into DuckDB with every column as text, named from the July 2026 file layout, with quote handling off and a strict field count; each file is then read a second time as whole lines to count lines and separators.
- **Alternatives considered:** letting DuckDB detect types would convert codes such as "01" to numbers and could turn bad values into blanks; loading into pandas would not fit the files comfortably in memory. Trusting the parser alone would leave its own errors unchecked.
- **How to read the result:** the raw layer holds exactly what the files hold; every later conversion is a separate, counted step.

### Structural checks before any outcome

- **Decision:** keys, coverage, window observability, exclusions, date anomalies and the evidence for A-001 to A-004 are counted before any default rate; two rules were clarified from these counts (revision 1.1).
- **Alternatives considered:** checking these alongside the first default rates would let the rates influence how the anomalies are handled.
- **How to read the result:** the counts show how much each rule affects; the rule changes were made without sight of any outcome.

### Clean layer and outcome build

- **Decision:** every Analysis Rule is applied once, in `sql/01_data_preparation.sql` steps 13–15; exclusions are flags, not deletions; every conversion uses `CAST`, so a value that does not convert stops the build. Where a default month's balance is reported as 0, EAD is the previous month's balance (revision 1.2).
- **Alternatives considered:** deleting excluded loans would hide them from the reconciliation; `TRY_CAST` would turn bad values into blanks; leaving the 129 zero-balance defaults without an EAD would drop them from loss measures.
- **How to read the result:** every count in later phases traces back to the raw files through `outputs/clean_reconciliation.csv`; `outputs/default_construction.csv` shows each default meets the rule inside its window.

---

# AI Assistance

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| Loading and structural-check SQL and notebooks | Wrote `sql/01_data_preparation.sql` steps 1–8 and the two notebooks, and tested the SQL on made-up rows | The author ran both notebooks from a restarted kernel; every check passed or was counted, `check_notebooks.py` reported no problems, and the column order was checked against the July 2026 file layout |
| Reading the results | Read the saved notebook outputs and proposed the rule clarifications and assumption statuses | The author chose each option; the figures quoted here come from the files in `outputs/` |
| Profile, clean layer, data dictionary and personal-data check | Wrote SQL steps 9–19, the notebook sections and the data dictionary, and drafted the cleaning log and this document's sections | Each SQL step was tested on made-up rows before the author ran it (a bug in `resolved` was found and fixed that way); the author ran every notebook from a restarted kernel and chose each treatment; `check_phase.py 1` re-ran both notebooks from a fresh kernel |

---

# Exit Checklist

## Data Understanding

- [x] Dataset fully profiled: every origination field by vintage (`outputs/profile_numeric.csv`, `outputs/profile_categorical.csv`, `outputs/profile_text.csv`) and the development sample (`outputs/dev_profile_*.csv`)
- [x] Variables understood: Variable Summary and `docs/data_dictionary.md`
- [x] Major business entities identified: loan (origination) and loan-month (performance); keys checked (`outputs/key_checks.csv`)

---

## Data Quality

- [x] Missing values assessed: Missing Values; "Not Available" codes by field and vintage
- [x] Duplicate records assessed: 0 repeated keys (`outputs/key_checks.csv`)
- [x] Invalid values investigated: every status a documented code; no XX month in any window
- [x] Outliers reviewed: no value outside the documented ranges; LGD outside 0–1 counted and kept
- [x] Timestamp integrity verified: 0 date parse failures; First Payment Date resets, termination dating and months before the First Payment Date recorded
- [x] Date format or locale set explicitly at import, and the date range matches the documented period: YYYYMM parsed with `%Y%m`; reporting months end in 2026-06 in every file

---

## Cleaning

- [x] Cleaning decisions documented: `docs/cleaning_log.md`
- [x] Raw data preserved: raw files linked and checksummed; raw layer kept as text
- [x] Processed dataset created: `clean_loans`, `clean_performance`
- [x] Raw-to-clean reconciliation recorded, with every difference explained: Raw-to-Clean Reconciliation; `outputs/clean_reconciliation.csv`
- [x] Checksum recorded and checked by the loading notebook: `notebooks/01_data_loading.ipynb`

---

## Documentation

- [x] Data Dictionary updated
- [x] Cleaning Log complete
- [x] Assumption Register updated: A-001 to A-004 tested; A-005 in Phase 2
- [x] Phase documentation complete
- [x] Methods Explained filled in for every method, rule or definition used in this phase
- [x] README updated: Progress, Reproducibility steps and Documentation table
- [x] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [x] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [x] `python3 tools/check_phase.py 1` passes (includes every notebook run from a fresh kernel): 11 December 2026, all checks PASS

## Credit Risk module

- [x] Treat sentinel values (96 and 98 in late-payment counts, 9999 for a missing score) as codes: flag them and keep them out of averages. The user guide's 9999, 999, 99 and 9 codes become empty values with `_na` flags in `clean_loans`; profiles and correlations exclude them
- [x] Keep a large block of missing values (missing income, say) as its own category instead of imputing it, and report its default rate. "Not available" bands built in `clean_loans` (DTI: 1,026 to 1,124 loans per vintage in 2006–2008); their default rates are reported in Phase 2 (step 2.3), so no default rate is read in Phase 1
- [x] Flag impossible values (age 0, utilisation above any plausible limit) and record each decision in the cleaning log. Checked: no value outside documented ranges, no non-numeric value, no CLTV below LTV (Cleaning Log, 2026-12-11)

---

# Phase Outcome

The 14 files match their checksums and documented shape, every date parses, and every key is unique. Structural checks before any outcome tested A-001 to A-004 and led to two clarifications (revision 1.1); the clean layer holds every loan with its outcome built from the Analysis Rules, and a third clarification on EAD (revision 1.2) was made before any default rate was computed. The minimum-defaults fallback applied: development is 2016 and 2017 Q1–Q2, out-of-time 2017 Q3–Q4. No impossible values were found; "Not Available" codes are categories, and six fields with no usable information are left out. The data is ready for Phase 2.

---
