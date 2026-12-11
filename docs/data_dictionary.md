# Data Dictionary

Reference for every column in the project tables. Updated whenever a variable is added or changed.

---

# Dataset Information

| Field | Value |
|--------|-------|
| Project | Mortgage Credit Risk & Expected Loss |
| Dataset | Freddie Mac Single-Family Loan-Level Dataset, sample files 2006–2008 and 2016–2019 |
| Source | [Freddie Mac](https://www.freddiemac.com/research/datasets/sf-loanlevel-dataset); field definitions from the July 2026 file layout and user guide |
| Owner | Freddie Mac (dataset terms: personal or internal use; aggregated results may be published) |
| Version | SHA-256 of each file in `data/raw/SHA256SUMS.txt` |
| Extraction Date | 29 October 2026 (download) |
| Currency / Units | US dollars (nominal); rates and ratios in percent; dates as months |
| Last Updated | 2026-12-11 |

---

# Dataset Summary

Tables in `data/processed/freddie_sflld.duckdb` (not committed), built by `notebooks/01_data_loading.ipynb` and `notebooks/02_cleaning_eda.ipynb` with `sql/01_data_preparation.sql`:

- `raw_origination`: one row per loan as read from the files, every value as text, plus `source_file`; 50,000 rows per vintage.
- `raw_performance`: one row per loan per reporting month as read from the files, every value as text, plus `source_file`.
- `clean_loans`: one row per loan (the same loans as `raw_origination`), typed, flagged, banded and with its outcome. Later phases read this table.
- `clean_performance`: one row per loan per reporting month from the First Payment Date on, typed. Later phases read this table for vintage curves and roll rates.
- Working tables: `check_loans` (structural fields per loan), `loan_outcomes` (outcome per loan, joined into `clean_loans`), and the check and profile tables whose results are saved in `outputs/`.

---

# Variable Dictionary

## `clean_loans`

| Variable | Data Type | Business Meaning | Valid Values / Units | Missingness | Cleaning Decisions | Notes |
|----------|-----------|------------------|----------------------|-------------|--------------------|------|
| `vintage` | Text | Origination year of the sample file | 2006–2008, 2016–2019 | None | From the file name | |
| `loan_id` | Text | Loan Sequence Number | PYYQnXXXXXXX | None | — | Unique across all files |
| `origination_quarter` | Text | Quarter in `loan_id` | 1–4 | None | Character 5 of `loan_id` | Used by the minimum-defaults fallback |
| `first_payment` | Date | First Payment Date | Month | None | Parsed with `%Y%m` | Not a predictor (leakage list) |
| `window_end` | Date | Last month of the outcome window | First Payment Date + 23 months | None | — | |
| `credit_score` | Integer | Classic FICO score at origination | 300–850 | Empty where the file has 9999 | "Not Available" code to empty value | |
| `credit_score_na` | Boolean | Credit score was "Not Available" | true / false | None | — | |
| `ltv` | Integer | Original loan-to-value | Percent | Empty where the file has 999 | As above | |
| `ltv_na` | Boolean | LTV was "Not Available" | true / false | None | — | |
| `cltv` | Integer | Original combined loan-to-value | Percent | Empty where the file has 999 | As above | |
| `cltv_na` | Boolean | CLTV was "Not Available" | true / false | None | — | |
| `dti` | Integer | Original debt-to-income ratio | Percent | Empty where the file has 999 | As above | 999 for every Relief Refinance loan |
| `dti_na` | Boolean | DTI was "Not Available" | true / false | None | — | |
| `mi_pct` | Integer | Mortgage insurance coverage | Percent; 0 = none | None | — | |
| `num_units` | Integer | Number of units | 1–4 | None | — | |
| `num_borrowers` | Integer | Number of borrowers | 1 or more | Empty where the file has 99 | As above | |
| `num_borrowers_na` | Boolean | Borrowers was "Not Available" | true / false | None | — | |
| `orig_upb` | Decimal | Original loan amount | US dollars | None | — | |
| `orig_rate` | Decimal | Original interest rate | Percent | None | — | |
| `orig_term` | Integer | Original term | Months | None | — | |
| `first_time_homebuyer` | Text | First-time homebuyer | Y, N, Not available | None | 9 to "Not available" | |
| `occupancy` | Text | Occupancy | P, I, S | None | — | |
| `channel` | Text | Origination channel | R, B, C, T | None | — | T only in 2006–2008 |
| `property_type` | Text | Property type | SF, PU, CO, CP, MH | None | — | |
| `loan_purpose` | Text | Loan purpose | P, C, N | None | — | |
| `property_state` | Text | Property state | Two-letter code | None | — | |
| `postal_code` | Text | First three digits of the postal code | Three digits, or Unknown | None | 000 to "Unknown" | |
| `msa` | Text | Metropolitan area code | Code, or "Not in an MSA or unknown" | None | Blank to named category | |
| `special_program` | Text | Special eligibility program | H, F, R, or "None or not disclosed" | None | Blank to named category | Disclosed from 1 March 2015 |
| `super_conforming` | Text | Above the conforming loan limit | Y, N | None | — | |
| `seller_name` | Text | Seller to Freddie Mac | Name, or OTHER | None | — | |
| `defect_96` | Boolean | Ended with Zero Balance Code 96 | true / false | None | — | Excluded from every rate and model |
| `relief_refinance` | Boolean | HARP Indicator Y | true / false | None | — | Descriptive only |
| `pandemic_window` | Boolean | 2016–2017 loan whose window reaches March 2020 | true / false | None | — | Left out of development and out-of-time |
| `model_eligible` | Boolean | None of the three flags above | true / false | None | — | |
| `sample` | Text | Sample the loan belongs to | development, out-of-time, descriptive only, excluded | None | Analysis Rules, with the minimum-defaults fallback | Not a predictor |
| `defaulted` | Boolean | Met the Default rule in its window | true / false | None | — | Target variable |
| `default_month` | Date | First default month | Month in the window | Empty if not defaulted | — | |
| `default_condition` | Text | Conditions met in the default month | a, b, c, or combinations such as a+c | Empty if not defaulted | — | a: 90+ days outside forbearance or disaster months; b: REO acquisition; c: credit-loss termination |
| `ead` | Decimal | Exposure at default | US dollars | Empty if not defaulted | Analysis Rules → EAD (revision 1.2) | |
| `final_month` | Date | Month of the loan's last record | Month | None | — | Followed to the end of the data |
| `final_code` | Text | Zero Balance Code on the last record | 01, 02, 03, 09, 15, 16, 96 | Empty if still active | — | |
| `resolved` | Boolean | Default whose outcome is known | true / false | None | Analysis Rules → Resolved default | |
| `loss` | Decimal | Loss on a resolved default | US dollars; 0 for a payoff after default | Empty if not resolved | Actual Loss as published | Excludes modification costs |
| `lgd` | Decimal | Loss ÷ EAD | Ratio | Empty if not resolved | Kept below 0 and above 1 | Capping decided in Phase 3 |
| `credit_score_band` | Text | Descriptive band | below 620, 620-659, 660-699, 700-739, 740-779, 780 and above, Not available | None | Analysis Rules → Descriptive bands | |
| `ltv_band`, `cltv_band` | Text | Descriptive band | up to 60, 61-70, 71-80, 81-90, 91-95, above 95, Not available | None | As above | |
| `dti_band` | Text | Descriptive band | up to 20, 21-30, 31-36, 37-43, 44-50, above 50, Not available | None | As above | |
| `loan_amount_band` | Text | Descriptive band | below 100,000 to 400,000 and above (nominal) | None | As above | |
| `units_band` | Text | Descriptive band | 1, 2-4 | None | As above | |
| `borrowers_band` | Text | Descriptive band | 1, 2 or more, Not available | None | As above | |
| `mortgage_insurance` | Text | Descriptive band | none, any | None | As above | |

## `clean_performance`

| Variable | Data Type | Business Meaning | Valid Values / Units | Missingness | Cleaning Decisions | Notes |
|----------|-----------|------------------|----------------------|-------------|--------------------|------|
| `vintage`, `loan_id` | Text | As in `clean_loans` | | None | — | (`loan_id`, `period`) is unique |
| `period` | Date | Reporting month | Month | None | Parsed with `%Y%m` | Months before the First Payment Date are left out |
| `month_on_book` | Integer | Months since the First Payment Date | 1 in the first payment month | None | — | |
| `in_window` | Boolean | Month is inside the outcome window | true for months 1–24 | None | — | |
| `status` | Text | Current Loan Delinquency Status | 00, 01, 02 … , RA, XX | None | — | |
| `months_delinquent` | Integer | Status as a number | 0 and above | Empty for RA and XX | — | |
| `forbearance_or_disaster` | Boolean | Borrower Assistance Plan F or Delinquency Due to Disaster Y | true / false | None | Blanks read as false | Flags exist from January 2014 |
| `modification_flag` | Text | Modification Flag | Y, P | Empty if never modified | — | |
| `zero_balance_code` | Text | Zero Balance Code | 01, 02, 03, 09, 15, 16, 96 | Empty while active | — | |
| `zero_balance_date` | Date | Zero Balance Effective Date | Month | Empty while active | — | Not used to date terminations (revision 1.1) |
| `current_upb` | Decimal | Current Actual UPB | US dollars | None | — | Rounded to $1,000 in the first six months |
| `zero_balance_removal_upb` | Decimal | Balance immediately before removal | US dollars | Empty while active | — | |
| `delinquent_accrued_interest`, `net_sales_proceeds`, `mi_recoveries`, `non_mi_recoveries`, `total_expenses`, `actual_loss`, `cumulative_mod_cost` | Decimal | Loss components | US dollars; recoveries negative, expenses positive | Filled at disposition | — | Actual Loss for codes 02, 03, 09, 15 |

---

# Engineered Variables

| Variable | Data Type | Business Objective | Creation Logic | Interpretation | Assumptions | Limitations |
|----------|-----------|--------------------|----------------|----------------|-------------|-------------|
| `defaulted`, `default_month`, `default_condition` | Boolean, Date, Text | The outcome the score predicts | First window month meeting condition a, b or c (Analysis Rules → Default) | Default within 24 months of the first payment | A-001, A-003, A-004 | A 24-month outcome, not lifetime |
| `ead` | Decimal | Exposure for expected loss | Analysis Rules → EAD | Balance owed at default | — | Rounded in the first six months |
| `resolved`, `loss`, `lgd` | Boolean, Decimal, Decimal | Loss severity | Analysis Rules → LGD, Resolved default | Share of EAD lost on resolved defaults | A-005 | Excludes modification costs |
| `sample`, `model_eligible` | Text, Boolean | Development, out-of-time and descriptive samples | Analysis Rules → Population exclusions, Development and out-of-time samples | Which loans build and test the score | — | Out-of-time is six months after development (fallback) |
| Bands and `_na` flags | Text, Boolean | Descriptive tables and "Not available" categories | Analysis Rules → Descriptive bands; Cleaning Log | — | — | Small bands flagged by the minimum segment size |

---

# Categorical Variables

| Variable | Categories | Notes |
|----------|------------|------|
| `occupancy` | P primary residence, I investment property, S second home | User guide |
| `channel` | R retail, B broker, C correspondent, T third party not specified | T only in 2006–2008 |
| `property_type` | SF single family, PU planned unit development, CO condominium, CP co-operative, MH manufactured housing | User guide |
| `loan_purpose` | P purchase, C cash-out refinance, N no-cash-out refinance | User guide |
| `special_program` | H Home Possible, F HFA Advantage, R Refi Possible, None or not disclosed | User guide |
| `zero_balance_code` | 01 prepaid or matured, 02 third-party sale, 03 short sale or charge-off, 09 REO disposition, 15 whole loan sale, 16 reperforming loan sale, 96 defect | User guide |
| `status` | 00 current; 01 30–59 days; 02 60–89; 03 90–119 and so on; RA REO acquisition; XX not available | No XX inside any window |

---

# Date & Time Variables

| Variable | Format | Time Zone | Description |
|----------|--------|-----------|-------------|
| `first_payment`, `window_end` | Date, first day of the month | Not applicable | First Payment Date and the end of the outcome window |
| `period` | Date, first day of the month | Not applicable | Reporting month, 2006-01 to 2026-06 in the raw data |
| `default_month`, `final_month`, `zero_balance_date` | Date, first day of the month | Not applicable | Outcome and termination months |

---

# Target Variable

| Field | Description |
|--------|-------------|
| Variable | `clean_loans.defaulted` |
| Business Meaning | The loan met the Default rule within 24 months of its First Payment Date |
| Positive Class | true: 90+ days delinquent outside forbearance or disaster months, REO acquisition, or a credit-loss termination |
| Negative Class | false: none of these in the window, including loans that paid off or were sold as reperforming |
| Class Balance | Reported in Phase 2 |
| Notes | Built in `sql/01_data_preparation.sql` step 14; checked in `outputs/default_construction.csv` |

---

# Primary Business Metrics

Defined in [PROJECT_INFO.md](../PROJECT_INFO.md) → Planned Success Metrics.

---

# Data Quality Notes

Recorded in [cleaning_log.md](cleaning_log.md). No impossible values were found; "Not Available" codes are kept as their own categories, six fields with no usable information are left out, and EAD for 129 defaults with a zero balance comes from the previous month.

---

# Variable Relationships

- LTV and CLTV correlate at 0.986 in the development sample (`outputs/dev_correlations.csv`).
- Every Relief Refinance loan has DTI 999, and LTV or CLTV above 105 in 2016–2018 occurs only among them (`outputs/relief_refinance_values.csv`).
- Performance, termination and outcome fields are recorded after origination and are never predictors (Phase 1 → Potential Data Leakage).

---

# External Reference Tables

| Table | Purpose | Source |
|-------|---------|--------|
| File layout, July 2026 | Field order and formats | Freddie Mac, `file_layout_july_2026.xlsx` (not committed) |
| General user guide, July 2026 | Field definitions and codes | Freddie Mac, `general_user_guide_july_2026.pdf` (not committed) |

---

# Change Log

| Date | Change | Reason |
|------|--------|--------|
| 2026-12-11 | Dictionary written for the raw and clean layers | Phase 1, step 1.7 |
