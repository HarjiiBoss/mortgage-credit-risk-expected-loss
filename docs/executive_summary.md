# Executive Summary

---

# Project Overview

| Field | Value |
|--------|-------|
| Project | Mortgage Credit Risk & Expected Loss |
| Repository | mortgage-credit-risk-expected-loss |
| Industry | Mortgage Lending |
| Domain | Credit Risk |
| Project Type | Portfolio Project |
| Analyst | Taofeek Salami |
| Date | 2026-12-12 |

---

# Business Problem

A mortgage lender decides at origination, using only what it knows then, whether to approve, decline or refer an application for manual review. This project builds an application score from origination fields on Freddie Mac's Single-Family Loan-Level sample data and sets out cut-off options with their expected loss.

Default means 90 or more days delinquent, REO acquisition, or a credit-loss termination (Zero Balance Code 02, 03, 09 or 15) within 24 months of the first payment date; forbearance and disaster months do not count toward 90 days.

---

# Business Objective

- Test whether a score built at origination ranks default risk on later loans it was not built on.
- Give the credit policy committee cut-off options with their expected loss.

---

# Key Findings

| Finding | Business Implication |
|----------|----------------------|
| The score passed the test fixed before it was built. On 24,289 out-of-time loans (originated 2017 Q3–Q4), its AUC was 0.809 (95% interval 0.775–0.841) against a threshold of 0.70, and the mean predicted default rate fell within the observed 95% interval overall and in all 10 risk bands. | The score can rank applications and estimate expected loss for loans like those Freddie Mac acquired in 2016–2017. |
| Declining the riskiest band (12.1% of out-of-time loans) and referring the next (11.2%) leaves an accepted default rate of 0.225%, against 0.552% for all loans. Declining two or three bands lowers it to 0.181% or 0.112%. | Each step lowers risk in the accepted book at the cost of more lending declined or referred; the committee chooses the trade-off. |
| Loss given default is 2.53% (95% interval 1.29–4.06%), counting defaults that later paid off as zero loss: 140 of the 172 resolved training defaults paid off with no recorded loss. Defaults that ended in a credit event alone had a median loss severity of 11.65% (82 resolutions, 2016–2017). At the loss severity of the 2006–2008 vintages (37.5%), out-of-time expected loss rises from 0.0135% to 0.200% of original balance. | The ranking of risk bands holds at either severity; the level of expected loss does not. |

---

# Recommendations

| Recommendation | Expected Benefit |
|----------------|------------------|
| Choose one of the three cut-off options, sizing the refer band (about 11% of applications in each) against underwriting capacity. | A cut-off set with its cost in declined and referred lending shown beside the risk it removes. |
| Price with expected loss at both loss severities until more post-crisis defaults have resolved: the base-case LGD rests on 172 resolved defaults among training loans originated 2016 to 2017 Q2. | Pricing that does not rest on post-crisis defaults that mostly paid off. |
| Each quarter, compare that quarter's applications with the development loans (originated 2016 to 2017 Q2) for population stability (PSI), and back-test observed against predicted default rates by risk band once each quarter's loans reach 24 months since first payment. | PSI warns when applicants move away from the population the score was built on; the back-test warns when the same applicants default at a different rate. The crisis vintages' score PSI was 0.052 (stable) while their default rates (1.81–4.47%) were about three to nine times those of 2016–2017 (0.50–0.63%), so PSI alone would not have warned. |

---

# Expected Business Impact

On out-of-time loans, declining the riskiest band would have turned away 64 of the 134 loans that defaulted within 24 months (47.8%), and 2,872 loans that did not default. Profit is not estimated: funding, operating and margin figures are not in the data.

---

# Risks & Limitations

- The score was built and tested on loans Freddie Mac acquired; declined applications and the results of manual review are not in the data.
- Its ranking was not tested on 2006–2008 loans; those vintages are used only for loss severity and to describe population shift.
- 89 of the 261 training defaults are unresolved; if they lose more than the resolved ones, expected loss is understated.
- Under a 180-day default definition the score still ranks well (AUC 0.833), but its default probabilities would need recalibrating.
- The results describe associations in these loans, not causes.

---

# Next Steps

- Present the three cut-off options and the dashboard to the credit policy committee.
- Add margin and cost data to set a profit-based cut-off.

---

# Supporting Deliverables

| Deliverable | Location |
|-------------|----------|
| README | README.md |
| Technical documentation | docs/ |
| SQL scripts and notebooks | sql/, notebooks/ |
| Dashboard | tableau/ |
| Presentation notes | docs/presentation_notes.md |

---

# Executive Takeaway

An application score built from seven origination fields ranks mortgage default risk on later loans it never saw (AUC 0.809), and its predicted default rate fell within the observed interval in every risk band. Declining the riskiest of ten risk bands (12.1% of later applications) and referring the next would have cut the accepted default rate from 0.552% to 0.225%.

The committee should choose among three such options with their costs in view, and price at both post-crisis and crisis loss severity: the level of expected loss, unlike the ranking, depends on which period's losses are assumed.
