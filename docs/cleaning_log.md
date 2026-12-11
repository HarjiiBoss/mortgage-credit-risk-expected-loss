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
| | | | |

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
| | | | |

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

Record important observations discovered during cleaning that may represent business or operational issues rather than data errors.

-

-

-

---

# Validation

Confirm that cleaning did not introduce unintended changes.

- [ ] Row counts reconciled
- [ ] Record counts verified
- [ ] Data types validated
- [ ] Business rules rechecked
- [ ] Summary statistics compared before and after cleaning
- [ ] Cleaning decisions reflected in the Data Dictionary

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
