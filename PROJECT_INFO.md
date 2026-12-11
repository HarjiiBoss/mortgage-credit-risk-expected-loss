# Mortgage Credit Risk & Expected Loss

<!-- Project charter. This is the one place where the Phase 0 scoping decisions are recorded: business question, hypotheses, metrics, decision rules, scope, risks and assumptions. Other documents link here instead of repeating them. -->

---

# Project Overview

| Field | Value |
|--------|-------|
| Project Title | Mortgage Credit Risk & Expected Loss |
| Repository | mortgage-credit-risk-expected-loss |
| Industry | Mortgage Lending |
| Analytics Domain | Credit Risk |
| Project Type | Portfolio Project |
| Playbook | v3.16.1 |
| Status | Phase 0 — Scoping |
| Author | Taofeek Salami |
| Date Created | 2026-12-10 |
| Last Updated | 2026-12-10 |

---

# Business Context

<!-- The business environment: the organisation or product, the current situation and why this analysis is needed. State where any description comes from if it cannot be verified. -->

---

# Business Problem

To be defined in Phase 0

<!-- Describe what needs to be solved, not the analysis that will be performed. -->

---

# Primary Business Question

Which loans, described only by what is known at origination (credit score, loan-to-value, debt-to-income, loan purpose, occupancy, channel and similar fields), carry an expected loss high enough that a mortgage credit policy should decline them or refer them for manual review at a cut-off?

A probability-of-default score built on origination fields is combined with loss given default and exposure from realised losses into expected loss ($EL = PD \times LGD \times EAD$) by risk band. Expected loss per risk band is reported as an input to pricing, not as a price.

**Decision supported:** where to set an origination cut-off, and whether loans beyond it are declined or referred for manual review.

---

# Supporting Analytical Questions

<!-- The questions that must be answered to support the primary business question. -->

-

---

# Hypotheses

<!-- For experiments and statistical tests. State whether tests are one-sided or two-sided. Delete this section if no formal tests are planned. -->

| Metric | Type | Null Hypothesis (H₀) | Alternative Hypothesis (H₁) |
|--------|------|----------------------|-----------------------------|
| | Primary | | |

---

# Analysis Rules

Set before any outcome data was examined.

| Rule | Value | Reason |
|------|-------|--------|
| Default | A loan defaults in the first month within the outcome window in which (a) Current Loan Delinquency Status is 03 or higher (90 or more days delinquent), (b) the status is RA (REO acquisition), or (c) the loan terminates with Zero Balance Code 02 (third-party sale), 03 (short sale or charge-off), 09 (REO disposition) or 15 (whole loan sale). A loan that has defaulted stays defaulted for this measure | 90 days past due is the default backstop in Basel and IFRS 9 and the threshold lenders report against. The four codes are the terminations for which the user guide fills Actual Loss, and a loan can reach them without a reported 90-day month |
| Observation point and outcome window | Observation point: origination; only fields known at origination are used as predictors. Outcome window: the reporting periods from the loan's First Payment Date to 23 months after it, inclusive. A month with status XX (not available) counts toward neither outcome; Phase 1 counts such months. Loans whose window is not fully observed are counted in Phase 1 and handled under A-002 | Mortgage default builds over the first years, so a short window misses most of it. Counted from First Payment Date because Loan Age resets after a modification (user guide). With 24 months, loans originated in 2016 and 2017 complete their window before March 2020; Phase 1 counts any that do not |
| Loans that end early | A loan that leaves the data before the end of its window with Zero Balance Code 01 (prepaid or matured) or 16 (reperforming loan securitisation), without an earlier default, counts as not defaulted | It was observed and did not default while on the book; excluding it would remove loans that paid off and raise the default rate. A judgement call |
| Forbearance and disaster months | A month with Borrower Assistance Plan F (forbearance) or Delinquency Due to Disaster Y does not count toward condition (a) of the Default rule. Conditions (b) and (c) still apply, and so does (a) in any month without these flags. Phase 2 reports how many loans this rule reclassifies, by vintage | During forbearance, payments are paused by agreement and delinquency status, counted from the last paid instalment, can keep rising (A-001); counting those months would measure enrolment in the 2020–21 relief programmes rather than inability to pay. With a 24-month window, 2016–2017 originations complete their window before March 2020, so the rule mainly affects the descriptive rates of the 2018–2019 vintages. The flags exist only from January 2014, so earlier forbearance cannot be identified |
| Unit | One loan (`loan_id`). The data has no borrower identifier, so a borrower with more than one loan in the sample is counted once per loan | The decision is made per loan application; the limitation is recorded because rates cannot be stated per borrower |
| Population exclusions | (1) Loans ending with Zero Balance Code 96 (confirmed underwriting or servicing defect before any credit event) are excluded from every rate and model, and counted by vintage in Phase 1. (2) Relief Refinance loans (HARP Indicator Y) are kept in vintage curves and descriptive rates and left out of scorecard development and validation, and counted by vintage in Phase 1. No other loan is excluded for missing or unusual values; those are handled in Phase 1 | (1) The loan returned to the seller, so its outcome is not observed, and the defect may affect the origination fields the score uses. (2) Relief refinances were underwritten under a streamlined programme, not the origination policy a cut-off would govern. Freddie Mac's Standard Dataset already excludes adjustable-rate, government-programme and credit-enhanced loans (user guide) |
| EAD | Current Actual UPB in the loan's first default month | A mortgage cannot be drawn further, so exposure is the balance owed when default occurs; it is known for every default, resolved or not. Balances are rounded to the nearest $1,000 in the first six months (user guide) |
| LGD | Actual Loss ÷ EAD, on resolved defaults only. Actual Loss is used as Freddie Mac computes it, which excludes modification costs | One denominator for EAD and LGD, so PD × LGD × EAD reconciles to recorded losses. Excluding modification costs follows the published field; it understates the loss on modified loans (limitation) |
| Resolved default | A defaulted loan that terminates with Zero Balance Code 02, 03, 09 or 15 with Actual Loss populated, or pays off (code 01) after defaulting, counted with a loss of 0. Defaults still active at the end of the data, with Actual Loss blank, or sold as reperforming (16) are unresolved, counted, and left out of LGD. Resolution is followed to the end of the data, beyond the outcome window | Measuring LGD only on known outcomes (Credit Risk module); keeping cured defaults that paid off avoids overstating LGD |
| Development and out-of-time samples | Development: loans originated in 2016, with a random hold-out drawn from them (share and seed set in Phase 3). Out-of-time: loans originated in 2017. 2006–2008 and 2018–2019 are used for vintage curves, descriptive rates and PSI against the development sample, never to build or test the score. If the 2016 development sample has fewer than 300 defaults after exclusions, development becomes 2016 and 2017 Q1–Q2 and out-of-time becomes 2017 Q3–Q4 | Both samples complete their 24-month window before March 2020, so the out-of-time test is under comparable conditions. 300 defaults gives 20 defaults per candidate variable for up to 15 variables, a judgement from events-per-variable guidance for logistic regression. Fixed before any binning (Credit Risk module) |
| Minimum segment size | A segment with fewer than 30 defaults or fewer than 300 loans is flagged: its rate is shown but not ranked or compared. Every default rate is reported with its numerator, denominator and a 95% Wilson interval | For low rates, precision depends mainly on the number of defaults: 30 defaults gives a 95% interval of about ±36% of the rate. The loan minimum keeps a segment with no or few defaults from reading as risk-free (0 defaults in 300 loans has a 95% upper bound of about 1.3%) |
| Descriptive bands | Fixed before any rate is computed, the same for every vintage; "Not available" codes form their own band. Credit score: below 620, 620–659, 660–699, 700–739, 740–779, 780 and above. LTV and CLTV: up to 60, 61–70, 71–80, 81–90, 91–95, above 95. DTI: up to 20, 21–30, 31–36, 37–43, 44–50, above 50. Original loan amount: below $100,000, $100,000–199,999, $200,000–299,999, $300,000–399,999, $400,000 and above (nominal). Categorical fields at their documented codes; units 1 against 2–4; borrowers 1 against 2 or more; mortgage insurance none against any. Original interest rate is not banded in Phase 2. Expected order: default rate falls as credit score rises and rises with LTV, CLTV and DTI; no expected order for loan amount or categorical fields | Edges follow common underwriting thresholds (620 credit score, 80 LTV, 36 and 43 DTI) so the tables read as a credit committee reads them, and do not depend on the outcome. Scorecard bins are separate and built on training data only in Phase 4. Interest rate levels differ by vintage, so a rate band would mostly measure the vintage. Loan amounts are not inflation-adjusted (limitation). The expected order is written first so the Phase 2 check against it is honest (Credit Risk module) |

**Blinding:** The rules above were written on 10 December 2026, before any default rate, delinquency count or loss figure was computed from the data. The only data rows viewed before then were one origination row and the first monthly performance row (reporting month 200701, delinquency status 00, before the first payment was due) of one 2007 loan, used on 29 October 2026 to check the field count against the July 2026 file layout. The author has not read published default or loss rates for this dataset. The rules are not blind to general knowledge: it is widely known that mortgages originated in 2006–2008 defaulted heavily in the financial crisis, so comparisons between crisis and post-crisis vintages are reported as descriptive, not as tests set up in advance.

---

# Stakeholders

| Stakeholder | Role | Decision Supported | Needs from the Result |
|-------------|------|--------------------|-----------------------|
| | | | |

---

# Business Objectives

-

---

# Success Criteria

-

---

# Scope

## Included

- Vintage default curves and roll rates across arrears buckets
- Expected loss from real balances and realised losses; loss given default measured on resolved defaults only
- A scorecard: weight of evidence, information value, logistic regression, points scaling
- Validation: AUC and Gini, KS, confusion matrix, recall and precision at the chosen cut-off, calibration, on a random hold-out and an out-of-time sample
- Out-of-time validation within comparable conditions; crisis against post-crisis vintages reported as a population shift (PSI), not as a test of the score. The development and out-of-time vintages and the outcome window are fixed in Phase 0, before any binning
- Population stability (PSI) between the development and out-of-time vintages
- COVID-period forbearance and payment deferral (2020–21) in the 2016–2019 vintages: the Phase 0 default definition states how forbearance, deferral and disaster-related delinquency months are treated before any default rate is seen
- Every item of the Credit Risk module in the [Data Analysis Playbook v3.16.1](https://github.com/HarjiiBoss/analytics-playbook/blob/v3.16.1/playbook/DATA_ANALYSIS_PLAYBOOK.md#credit-risk-from-project-8)

## Excluded

- Reject inference: the data holds only loans Freddie Mac acquired, with no declined applications, so the score describes acquired loans only
- Profit-based pricing and cut-offs: funding and operating costs are not in the data; expected loss per band is reported as an input to pricing, profit is not
- Capital (Basel IRB), stress testing and IFRS 9 expected credit loss: the data carries no macroeconomic series or forward-looking scenarios
- Collections strategy: no record of what treatment each delinquent loan received
- Origination years 2009–2015, which are not in the Dataset Library copy
- Causal claims, such as underwriting changes causing lower default in later vintages: the data is observational
- Publishing loan-level rows or anything they can be recreated from, including loan-level scores in outputs/ or the Tableau workbook: the dataset terms allow code and aggregated results only

---

# Expected Deliverables

<!-- Keep the items that apply. -->

- [ ] README
- [ ] Executive Summary
- [ ] Technical Report
- [ ] SQL Scripts
- [ ] Python Notebooks
- [ ] Dashboard
- [ ] Presentation
- [ ] Data Dictionary
- [ ] Cleaning Log
- [ ] Assumption Register
- [ ] Project Glossary

---

# Available Data

<!-- Copy source, licence, access date and integrity check from data/raw/SOURCE.txt and data/raw/SHA256SUMS.txt (Playbook Phase 1 → Dataset Library). -->

| Dataset | Source | Publisher/uploader | Refresh Frequency | Status |
|----------|--------|--------------------|-------------------|--------|
| | | | | |

**Money fields:** original UPB; Current Actual UPB, interest-bearing UPB and deferred (non-interest-bearing) UPB each month; Zero Balance Removal UPB; and, at property disposition, delinquent accrued interest, net sale proceeds, MI and non-MI recoveries, expenses (legal, maintenance, taxes and insurance, miscellaneous) and Actual Loss (filled for Zero Balance Codes 02, 03, 09 and 15). Modification costs are disclosed separately. A mortgage has no credit limit, so exposure is the balance. Expected loss can therefore be computed from real balances and losses (Analysis Rules: EAD, LGD, Resolved default). Field list from the July 2026 user guide; Phase 1 confirms each field is populated as documented.

---

# Planned Analytical Approach

<!-- One bullet per phase: what will be done and why. -->

- **Phase 1:**
- **Phase 2:**
- **Phase 3:**
- **Phase 4:**
- **Phase 5:**

---

# Planned Success Metrics

| Metric | Business Meaning | Notes |
|---------|------------------|-------|
| | | |

<!-- For each metric, add a block answering the ten questions of the Business Metric Design Framework (Playbook Principle 6). Phase 2 checks the unit, denominator and time window. -->

## [Metric name] ([primary / secondary / guardrail])

| Question | Answer |
|----------|--------|
| What is measured? | |
| Why does it matter? | |
| How is it calculated? | |
| What is one unit? | |
| What is the denominator? | |
| Over what time window? | |
| In what units or currency? | |
| What assumptions exist? | |
| What are the limitations? | |
| How will decisions change? | |

---

# Known Risks

| Risk | Potential Impact | Mitigation |
|------|------------------|------------|
| | | |

---

# Constraints

<!-- Data, time, tool and resource limits, for example platform quotas or missing variables. -->

-

---

# Initial Assumptions

| Assumption | Reason | Validation Planned |
|------------|--------|--------------------|
| | | |

This table is the Phase 0 snapshot. Validation results are tracked in [docs/assumption_register.md](docs/assumption_register.md).

---

# Dependencies

<!-- Anything required before analysis can begin: access, accounts, credentials, data. Tick each when it is in place. -->

- [ ]

---

# Planned Workflow

- [ ] Phase 0 — Scoping & Project Setup
- [ ] Phase 1 — Data Loading, Cleaning & Exploration
- [ ] Phase 2 — Business Analysis
- [ ] Phase 3 — Analytical Method Selection
- [ ] Phase 4 — Advanced Analytics & Modelling
- [ ] Phase 5 — Reporting, Communication & Publication

---

# Project Notes

<!-- Facts confirmed during the project, with where they were confirmed, kept separate from points that can only be taken from documentation. -->

---

# Revision History

| Date | Version | Summary |
|------|---------|---------|
| 2026-12-10 | 1.0 | Initial project charter created. |
