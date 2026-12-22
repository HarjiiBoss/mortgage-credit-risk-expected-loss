# Presentation Notes

> This document supports the preparation and delivery of presentations based on the completed analytical project.
>
> It is intended to help structure the narrative, anticipate stakeholder questions, and ensure that technical findings are communicated in a clear, business-focused manner.
>
> Slides should support the presentation—not replace it.

---

# Presentation Overview

| Field | Value |
|--------|-------|
| Project | Mortgage Credit Risk & Expected Loss |
| Audience | Credit policy committee, with the head of credit risk attending |
| Presenter | Taofeek Salami |
| Date | Prepared 2026-12-22 |
| Duration | 10 minutes, then questions |
| Presentation Type | Stakeholder briefing, presented from the Tableau dashboard |

---

# Presentation Objective

- The committee can compare the three cut-off options: what each declines and refers, and the default rate it leaves among accepted loans.
- The head of credit risk sees the evidence that the score is fit for use: its result on later loans, against a pass mark fixed before any model was fitted.
- The audience leaves with a decision to make (which option, sized against underwriting capacity) and knows that the level of expected loss depends on the loss severity assumed.

---

# Audience

| Audience | Primary Interest |
|----------|------------------|
| Credit policy committee | Where to set the cut-off and the refer band, and what each choice costs in lending declined |
| Head of credit risk | Whether the score is fit for use, and how it will be monitored |

---

# Core Message

> The score ranks default risk on later loans it was not built on (AUC 0.809), so the committee can choose among three cut-off options with their costs in view, and should price at both loss severities, because the level of expected loss depends on which period's losses are assumed.

---

# Story Structure

```
Situation
↓
Business Problem
↓
Evidence
↓
Key Insights
↓
Recommendations
↓
Expected Business Impact
```

---

# Presentation Outline

| Step | Minutes | Purpose | Key Message |
|------|--------:|---------|-------------|
| 1 | 1 | Decision needed and default definition | Choose one of three cut-off options. Default means 90 or more days delinquent, REO acquisition, or a credit-loss termination within 24 months of the first payment date; forbearance and disaster months do not count toward 90 days |
| 2 | 2 | Can the score be trusted? (KPI 01, chart 04) | On 24,289 later loans its AUC was 0.809 against a threshold of 0.70, and the predicted default rate fell within the observed 95% interval in all 10 risk bands |
| 3 | 3 | The three options (chart 05) | The accepted default rate falls from 0.552% to 0.225%, 0.181% or 0.112% as one, two or three bands are declined |
| 4 | 2 | Expected loss (chart 06, both settings of the LGD scenario control) | Expected loss is 0.0135% of original balance at base-case severity and 0.200% at crisis severity |
| 5 | 1 | Recommendation (recommendation panel) | Choose an option, price at both severities, and check stability and back-test every quarter |
| 6 | 1 | Limits | Loans Freddie Mac acquired only; no declined applications, margins or costs in the data |

---

# Key Talking Points

## Business Context

- The data is Freddie Mac's Single-Family Loan-Level sample: 50,000 loans per origination year for 2006–2008 and 2016–2019.
- The score was built on loans originated 2016 to 2017 Q2 and tested on loans originated 2017 Q3–Q4.

---

## Business Problem

- The lender decides at origination, using only what it knows then, whether to approve, decline or refer an application. The cut-off has to show the lending turned away beside the risk removed.

---

## Methodology

- The score uses seven origination fields: credit score, number of borrowers, debt-to-income, loan-to-value, first-time homebuyer status, loan purpose and loan amount.
- Loans are sorted into ten risk bands by score, band 1 the riskiest. Expected loss for a band is its probability of default × loss given default × exposure at default.
- The pass mark (AUC of at least 0.70, and predicted default rates that match observed ones) was fixed before any model was fitted.

---

## Key Findings

- The score passed: AUC 0.809 (95% interval 0.775–0.841), with the mean predicted default rate within the observed 95% interval overall and in all 10 risk bands.
- Option 1 declines band 1 (12.1% of loans) and refers band 2 (11.2%), leaving an accepted default rate of 0.225% against 0.552% for all loans.
- Base-case loss given default is 2.53%, counting defaults that later paid off as zero loss. At the 2006–2008 vintages' 37.5%, expected loss rises from 0.0135% to 0.200% of original balance.

---

## Recommendations

- Choose one of the three cut-off options, sizing the refer band (about 11% of applications in each) against underwriting capacity.
- Price with expected loss at both loss severities until more post-crisis defaults have resolved.
- Each quarter, compare that quarter's applications with the development loans for population stability (PSI), and back-test observed against predicted default rates by risk band once each quarter's loans reach 24 months since first payment.

---

## Business Impact

- On out-of-time loans, declining the riskiest band would have turned away 64 of the 134 loans that defaulted within 24 months (47.8%), and 2,872 loans that did not default. Profit is not estimated, because funding, operating and margin figures are not in the data.

---

# Demonstrations

| Item | Purpose |
|------|---------|
| [Tableau dashboard](https://public.tableau.com/app/profile/taofeek.salami/viz/MortgageCreditRiskExpectedLoss/DB01-Cut-offOptionsandExpectedLoss), charts 04 and 05 | Show predicted against observed default rates by band, then the three options side by side |
| Tableau dashboard, LGD scenario control | Switch from Base case to Crisis: KPI 03 and chart 06 change, the order of the bands does not |
| `outputs/chart_04_vintage_curves.png` | Show how far the crisis vintages' default rates were from later ones, if asked about 2006–2008 |

---

# Questions to Anticipate

| Question | Response |
|----------|----------|
| Which of the three options do you recommend? | The data shows the trade-off but not which option pays best: it has no margin, funding or operating costs. The committee chooses, starting from how many referred applications underwriting can review. Options 1 and 2 have overlapping 95% intervals (0.167–0.305% and 0.126–0.259%), so the difference between those two rates is less certain than the loans they decline (2,936 against 5,660) |
| Why is loss given default only 2.53%? | 140 of the 172 resolved training defaults later paid off with no recorded loss, and they count as zero loss. Defaults that ended in a credit event alone had a median loss severity of 11.65%. Another 89 training defaults are unresolved; if they lose more, 2.53% is too low. This is why the recommendation is to price at both severities |
| Would the score have worked in 2007? | Not tested. The 2006–2008 loans are used only for loss severity and to describe population shift. Their default rates (1.81–4.47%) were about three to nine times those of 2016–2017 (0.50–0.63%), while the score's PSI was 0.052, which reads as stable. A stable PSI does not show that default rates will hold, so the back-test is needed as well |
| What does declining band 1 cost in good loans? | On the out-of-time loans, 2,872 that did not default, to turn away 64 that did. Band 1's observed default rate was 2.18%, so most loans in the riskiest band did not default |
| Why leave forbearance months out of the default definition? | Forbearance is an agreed pause or reduction in payments, so arrears that build up during it can reflect the relief programme and not credit risk. The rule was set before any default rate was seen. It matters most for later loans: counting those months would put 2018 and 2019 at 2.52% and 4.55% instead of 0.59% and 0.53%. The score still passes its test with those months counted (AUC 0.792) |
| What about applications that are already declined? | They are not in the data, which holds only loans Freddie Mac acquired. The score describes that population, and applying it to a wider pool of applicants would need its own test |

---

# Risks During Presentation

- Reading "accepted default rate" as covering referred loans: they are not counted as accepted, and the result of a manual review is not in the data.
- Quoting expected loss without its severity: always give 0.0135% and 0.200% together.
- Reading the bands as causes of default: the results describe associations in these loans.
- Moving the result to a stricter definition: at 180 or more days delinquent the score still ranks well (AUC 0.833), but its default probabilities would need recalibrating.

---

# Presentation Checklist

Before presenting, confirm:

- [x] Business objective is clear.
- [x] Story follows a logical sequence.
- [x] Every claim is supported by evidence.
- [x] Visualizations are accurate.
- [x] Recommendations are actionable.
- [x] Technical language matches the audience.
- Timing has been rehearsed: not applicable. The briefing was written for a portfolio project and has not been presented; rehearse it before any real presentation.
- [x] Questions have been anticipated.

---

# Follow-up Actions

- Share the Tableau Public link and the repository.
- Ask underwriting operations how many referred applications they can review, to size the refer band.
- Ask finance for margin and cost data, to set a profit-based cut-off.
- Record any question that could not be answered, and add it to Questions to Anticipate.

---

# Presentation Notes

- Present from the dashboard, with the LGD scenario control at Base case. Switch to Crisis once, in step 4, and leave the first three steps on the charts that do not change.
