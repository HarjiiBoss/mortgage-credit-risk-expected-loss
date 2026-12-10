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

# Decision Rules

<!-- For experiments. Set before the data is downloaded or examined (Playbook Part II, Phase 0). Include: significance level, minimum effect of interest (δ) or why none could be justified, what each outcome means, whether guardrails can block the decision, and whether the author had seen published results for this dataset. Delete this section if the project does not test a change. -->

Set before any data was examined.

**Significance level:**

**Minimum effect of interest:**

| Outcome | Rule | Reason |
|---------|------|--------|
| | | |

**Guardrail:**

**Blinding:**

---

# Analysis Rules

<!-- For observational projects (no randomised change), in place of Decision Rules above. Set before any query or notebook returns outcome data (Playbook Part II, Phase 0 → Analysis Rules for Observational Projects). Typical rules: minimum segment size, how many comparisons are corrected and how, the size of difference worth acting on. Every rule has its reason; a judgement call is stated as one. Delete this section for experiments. -->

Set before any outcome data was examined.

| Rule | Value | Reason |
|------|-------|--------|
| | | |

**Blinding:**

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
