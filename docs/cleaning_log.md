# Cleaning Log

# Dataset Information

| Field | Value |
|--------|-------|
| Project | Mortgage Credit Risk & Expected Loss |
| Dataset | Freddie Mac Single-Family Loan-Level Dataset, sample files 2006–2008 and 2016–2019 |
| Source | Raw layer `raw_origination`, `raw_performance` (`notebooks/01_data_loading.ipynb`); profile in `notebooks/02_cleaning_eda.ipynb` |
| Last Updated | 2026-12-11 |

---

# Cleaning Principles

Before recording a cleaning action, answer four questions:

1. What problem was observed?
2. How common was the problem?
3. What action was taken?
4. Why was that action appropriate?

Cleaning decisions should preserve analytical evidence whenever possible.

---

# Cleaning Log

| Date | Variable(s) | Issue Observed | Extent / Frequency | Action Taken | Justification | Potential Impact |
|------|-------------|----------------|--------------------|--------------|---------------|------------------|
| 2026-12-11 | `vantage_score_4`, `amortization_type`, `interest_only`, `prepay_penalty`, `valuation_method` | One value, or "Not Available", for (almost) every loan | VantageScore 9999 for every loan; FRM and N for every loan; prepayment penalty Y for 91 (2006) and 48 (2007) loans only; valuation method 7 for every 2006–2016 loan and 44,564 to 49,555 per vintage in 2017–2019 (`outputs/profile_numeric.csv`, `outputs/profile_categorical.csv`) | Left out of every analysis and every candidate predictor; kept in the raw layer | A field with one value in the development sample carries no information for the score | None on the score; listed under Variables Removed |
| 2026-12-11 | `fico`, `dti`, `ltv`, `cltv`, `num_borrowers`, `first_time_homebuyer` | The user guide's "Not Available" codes (9999, 999, 99, 9) | DTI 999: 31 to 2,528 per vintage; credit score 9999: 0 to 46; LTV, CLTV, borrowers and first-time buyer codes: 0 to 23 per vintage (`outputs/profile_numeric.csv`, `outputs/profile_categorical.csv`) | In the clean layer each code becomes an empty numeric value with a yes/no flag (`<field>_na`) and its own "Not available" band; never averaged or imputed | Credit Risk module: sentinel values are codes, and a block of missing values keeps its own category with its own default rate | The "Not available" bands are reported in Phase 2; small ones fall under the minimum segment size |
| 2026-12-11 | `msa`, `special_program`, `postal_code`, `channel` | Blanks and codes whose meaning the user guide documents | MSA blank: 4,574 to 11,356 per vintage; special program blank: every 2006–2008 loan and 44,331 to 48,942 per vintage in 2016–2019; postal code 000: 1 loan (2006); channel T only in 2006–2008 (`outputs/profile_categorical.csv`, `outputs/profile_text.csv`) | Named categories: "Not in an MSA or unknown", "None or not disclosed" (disclosed only for loans funded on or after 1 March 2015), "Unknown"; channel T kept as its own value | Keeps the guide's stated meaning instead of treating it as missing | Channel and special program categories are not comparable across eras; noted in Phase 2 |
| 2026-12-11 | All origination fields | Values outside documented ranges, non-numeric values, CLTV below LTV | 0 in every field and vintage (`outputs/profile_numeric.csv`, `outputs/cltv_below_ltv.csv`) | None needed | Credit Risk module: impossible values checked and none found | None |
| 2026-12-11 | All raw columns | Every value loaded as text | Every column of both raw tables | Typed in the clean layer with explicit casts (`CAST`, which stops on any value that does not convert); YYYYMM fields parsed with `%Y%m` | Nothing is converted silently; a bad value stops the build instead of becoming a blank | None: no conversion failed (the build completed) |
| 2026-12-11 | `raw_performance` | Reporting months before the First Payment Date | 41,460 to 45,926 loan-months per vintage (`outputs/clean_reconciliation.csv`) | Left out of `clean_performance`; counted in the reconciliation | Outside every outcome window; the user guide describes them as months before the first payment | None on any measure |
| 2026-12-11 | Default, EAD, loss, LGD | Outcome built from the Analysis Rules | Every loan (`outputs/default_construction.csv`) | `loan_outcomes` and `clean_loans`: default month and condition, EAD, final record, resolved, loss and LGD | Analysis Rules (Default, Observation point and outcome window, Loans that end early, Forbearance and disaster months, EAD, LGD, Resolved default) | No default month falls outside its window |
| 2026-12-11 | EAD | Balance reported as 0 in the default month | 129 defaults across 2006–2018, each with a positive balance the month before (`notebooks/02_cleaning_eda.ipynb`, first build) | EAD taken from the previous month's balance (Analysis Rules revision 1.2) | A loan 90 or more days behind still owes its balance | 0 defaults without an EAD after the change (`outputs/ead_check.csv`) |
| 2026-12-11 | LGD | Loan-level LGD below 0 or above 1 | Below 0: 2 to 25 per vintage; above 1: 47, 111 and 105 in 2006–2008, 0 to 4 in 2016–2019 (`outputs/default_construction.csv`) | Counted and kept, as the LGD metric says | A recovery above the balance gives a gain; accrued interest and expenses can take a loss above the balance | Whether to cap LGD is decided with the LGD method in Phase 3 |
| 2026-12-11 | Sample | Minimum-defaults fallback | 213 eligible 2016 defaults, below 300 (`outputs/fallback_check.csv`) | Fallback applied as written: development is 2016 and 2017 Q1–Q2 (47,410 and 23,707 loans), out-of-time 2017 Q3–Q4 (24,309) (`outputs/sample_counts.csv`) | Analysis Rules -> Development and out-of-time samples | The out-of-time sample is six months later than development instead of a year |

---

# Missing Value Treatment

Document how missing values were handled.

| Variable | Missing (%) | Method Used | Justification |
|----------|-------------|-------------|---------------|
| `dti`, `fico`, `ltv`, `cltv`, `num_borrowers`, `first_time_homebuyer` | Counts by vintage in the Cleaning Log row of 2026-12-11 | Own "Not available" category with a flag; no imputation | Credit Risk module; see the Cleaning Log |

---

# Duplicate Records

Document duplicate observations and how they were addressed.

| Dataset / Table | Duplicate Count | Action Taken | Justification |
|-----------------|-----------------|--------------|---------------|
| `raw_origination` (`loan_id`) and `raw_performance` (`loan_id`, `period`) | 0 (`outputs/key_checks.csv`) | None needed | The notebook stops on any repeated key |

---

# Data Type Corrections

Record variables whose data types were modified.

| Variable | Original Type | New Type | Reason |
|----------|---------------|----------|--------|
| Credit score, LTV, CLTV, DTI, MI %, units, borrowers, term | Text | Integer (empty where the "Not Available" code was) | Numbers and bands; codes kept as flags |
| Original UPB, rate, balances and loss fields | Text | Decimal | Amounts |
| First Payment Date, reporting month, Zero Balance Effective Date | Text (YYYYMM) | Date (first day of the month) | Windows and month arithmetic |
| Delinquency status | Text | Text, plus `months_delinquent` as an integer (empty for RA and XX) | RA and XX are codes, not numbers |

---

# Category Standardization

Document category cleaning and standardization.

| Variable | Original Value(s) | Standardized Value | Reason |
|----------|-------------------|--------------------|--------|
| `msa` | blank | Not in an MSA or unknown | User guide meaning of a blank |
| `special_program` | blank | None or not disclosed | Disclosed only for loans funded on or after 1 March 2015 (user guide) |
| `postal_code` | 000 | Unknown | User guide code |

---

# Outlier Treatment

Record all decisions involving extreme observations.

| Variable | Detection Method | Action Taken | Justification | Notes |
|----------|------------------|--------------|---------------|------|
| | | | | |

---

# Feature Corrections

Record corrections made to incorrect or inconsistent values.

| Variable | Issue | Action Taken | Justification |
|----------|-------|--------------|---------------|
| | | | |

---

# Records Removed

If rows were removed, document the decision.

| Reason | Rows Removed | Percentage | Justification |
|--------|--------------|------------|---------------|
| Reporting months before the First Payment Date (`clean_performance` only) | 41,460 to 45,926 loan-months per vintage | Counted in `outputs/clean_reconciliation.csv` | Outside every outcome window |

No loan is removed: Zero Balance Code 96, Relief Refinance and pandemic-window loans are flags in `clean_loans`.

---

# Variables Removed

If variables were excluded from the analysis, document why.

| Variable | Reason for Removal | Impact on Analysis |
|----------|--------------------|--------------------|
| `vantage_score_4` | "Not Available" for every loan | None |
| `amortization_type` | FRM for every loan (the Standard Dataset holds fixed-rate loans only) | None |
| `interest_only` | N for every loan | None |
| `prepay_penalty` | Y for 139 loans in 2006–2007 only; none in the development sample | None on the score |
| `valuation_method` | "Not Available" for every loan up to 2016 and most loans after; no variation in the development sample | None on the score |

---

# Data Quality Findings

- The Zero Balance Effective Date is later than its record's reporting month for 21 to 67 loans per vintage (`outputs/structural_checks.csv`); terminations are dated by the reporting month (revision 1.1).
- The Due Date of Last Paid Installment is filled on 5,632 to 38,472 loan-months per vintage and falls after the reporting month on 130 to 1,459 of them; no rule uses it.
- 129 default months report a balance of 0 after a positive balance the month before; EAD uses the previous month (revision 1.2).

---

# Validation

- [x] Row counts reconciled: loans and loan-months (`outputs/clean_reconciliation.csv`)
- [x] Record counts verified: keys unique, every loan in both files (`outputs/key_checks.csv`)
- [x] Data types validated: every conversion by `CAST`; the build completed with no failure
- [x] Business rules rechecked: no default month outside its window; 0 defaults without an EAD (`outputs/default_construction.csv`, `outputs/ead_check.csv`)
- [x] Summary statistics compared before and after cleaning: original balance totals equal to the cent (`outputs/clean_reconciliation.csv`)
- [x] Cleaning decisions reflected in the Data Dictionary

---

# Related Documentation

- Data Dictionary
- Assumption Register
- Phase 1 Documentation
- Project Glossary

---

# Notes

Record any additional observations or decisions related to data preparation that are not captured elsewhere.

---
