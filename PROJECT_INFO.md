# Mortgage Credit Risk & Expected Loss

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
| Status | Phase 3 complete; Phase 4 in progress |
| Author | Taofeek Salami |
| Date Created | 2026-12-10 |
| Last Updated | 2026-12-12 |

---

# Business Context

The analysis takes the view of a mortgage lender's credit-risk team setting origination policy for conforming, fully amortising fixed-rate loans in the United States. The stakeholders below are roles, not a real organisation. The data is a public random sample of loans that Freddie Mac acquired from lenders: 50,000 loans per origination year for 2006–2008 and 2016–2019, with their monthly performance and, for loans that ended in a credit event, the realised loss (user guide, July 2026). The two groups of years give one portfolio originated before the 2007–2009 financial crisis and one originated after it.

---

# Business Problem

A lender has to decide, when a loan is originated, whether to approve it, decline it or refer it for manual review, using only what is known at that point. Approving loans that later default produces credit losses; declining or referring too many turns away good lending and loads the review team. The lender needs a consistent, evidence-based way to rank applications by expected loss and a cut-off that states the trade-off.

---

# Primary Business Question

Which loans, described only by what is known at origination (credit score, loan-to-value, debt-to-income, loan purpose, occupancy, channel and similar fields), carry an expected loss high enough that a mortgage credit policy should decline them or refer them for manual review at a cut-off?

A probability-of-default score built on origination fields is combined with loss given default and exposure from realised losses into expected loss ($EL = PD \times LGD \times EAD$) by risk band. Expected loss per risk band is reported as an input to pricing, not as a price.

**Decision supported:** where to set an origination cut-off, and whether loans beyond it are declined or referred for manual review.

---

# Supporting Analytical Questions

1. How do 24-month default rates and vintage default curves differ across origination years, before and after the financial crisis? (Phase 2)
2. How do default rates vary across origination bands (credit score, LTV, CLTV, DTI, loan amount, categorical fields), and do they follow the expected order? (Phase 2)
3. How do loans move between arrears buckets from month to month, and how often do they cure? (Phase 2)
4. What share of the balance is lost on resolved defaults, and how many defaults are unresolved? (Phase 2)
5. How well does a scorecard built on origination fields rank and predict default on a random hold-out and on the out-of-time sample? (Phase 4)
6. What expected loss rate does each risk band carry, and what decline, refer and accept shares and accepted default rate would each cut-off option give? (Phase 4)
7. How far do the out-of-time, 2018–2019 and crisis-era populations differ from the development sample? (Phase 4)

---

# Analysis Rules

Set before any outcome data was examined.

| Rule | Value | Reason |
|------|-------|--------|
| Default | A loan defaults in the first month within the outcome window in which (a) Current Loan Delinquency Status is 03 or higher (90 or more days delinquent), (b) the status is RA (REO acquisition), or (c) the loan terminates with Zero Balance Code 02 (third-party sale), 03 (short sale or charge-off), 09 (REO disposition) or 15 (whole loan sale). A loan that has defaulted stays defaulted for this measure. A termination is dated by the reporting month of the record that carries its Zero Balance Code, not by the Zero Balance Effective Date | 90 days past due is the default backstop in Basel and IFRS 9 and the threshold lenders report against. The four codes are the terminations for which the user guide fills Actual Loss, and a loan can reach them without a reported 90-day month. The dating sentence was added after the Phase 1 structural checks (11 December 2026), before any default rate was computed: the effective date is later than its record's reporting month for 21 to 67 loans per vintage, and reading every condition by reporting month keeps one monthly timeline |
| Observation point and outcome window | Observation point: origination; only fields known at origination are used as predictors. Outcome window: the reporting periods from the loan's First Payment Date to 23 months after it, inclusive. A month with status XX (not available) counts toward neither outcome; Phase 1 counts such months. Loans whose window is not fully observed are counted in Phase 1 and handled under A-002 | Mortgage default builds over the first years, so a short window misses most of it. Counted from First Payment Date because Loan Age resets after a modification (user guide). With 24 months, loans originated in 2016 and 2017 complete their window before March 2020; Phase 1 counts any that do not |
| Loans that end early | A loan that leaves the data before the end of its window with Zero Balance Code 01 (prepaid or matured) or 16 (reperforming loan securitisation), without an earlier default, counts as not defaulted | It was observed and did not default while on the book; excluding it would remove loans that paid off and raise the default rate. A judgement call |
| Forbearance and disaster months | A month with Borrower Assistance Plan F (forbearance) or Delinquency Due to Disaster Y does not count toward condition (a) of the Default rule. Conditions (b) and (c) still apply, and so does (a) in any month without these flags. Phase 2 reports how many loans this rule reclassifies, by vintage | During forbearance, payments are paused by agreement and delinquency status, counted from the last paid instalment, can keep rising (A-001); counting those months would measure enrolment in the 2020–21 relief programmes rather than inability to pay. With a 24-month window, 2016–2017 originations complete their window before March 2020, so the rule mainly affects the descriptive rates of the 2018–2019 vintages. The flags exist only from January 2014, so earlier forbearance cannot be identified |
| Unit | One loan (`loan_id`). The data has no borrower identifier, so a borrower with more than one loan in the sample is counted once per loan | The decision is made per loan application; the limitation is recorded because rates cannot be stated per borrower |
| Population exclusions | (1) Loans ending with Zero Balance Code 96 (confirmed underwriting or servicing defect before any credit event) are excluded from every rate and model, and counted by vintage in Phase 1. (2) Relief Refinance loans (HARP Indicator Y) are kept in vintage curves and descriptive rates and left out of scorecard development and validation, and counted by vintage in Phase 1. No other loan is excluded for missing or unusual values; those are handled in Phase 1 | (1) The loan returned to the seller, so its outcome is not observed, and the defect may affect the origination fields the score uses. (2) Relief refinances were underwritten under a streamlined programme, not the origination policy a cut-off would govern. Freddie Mac's Standard Dataset already excludes adjustable-rate, government-programme and credit-enhanced loans (user guide) |
| EAD | Current Actual UPB in the loan's first default month; when the first default month is the month the loan terminates, Zero Balance Removal UPB (the balance immediately before removal); when the default month's Current Actual UPB is reported as 0, the Current Actual UPB of the month before. Phase 1 checks what Current Actual UPB shows in termination and RA months | A mortgage cannot be drawn further, so exposure is the balance owed when default occurs; it is known for every default, resolved or not. At termination the balance is removed, so the removal balance is the exposure. Balances are rounded to the nearest $1,000 in the first six months (user guide). The zero-balance clause was added after the clean layer was first built and its construction counts were read (11 December 2026), before any default rate was computed: 129 defaults across six vintages had a balance of 0 in their default month and a positive balance the month before; a loan 90 or more days behind still owes its balance |
| LGD | Actual Loss ÷ EAD, on resolved defaults only. Actual Loss is used as Freddie Mac computes it, which excludes modification costs | One denominator for EAD and LGD, so PD × LGD × EAD reconciles to recorded losses. Excluding modification costs follows the published field; it understates the loss on modified loans (limitation) |
| Resolved default | A defaulted loan that terminates with Zero Balance Code 02, 03, 09 or 15 with Actual Loss populated, or pays off (code 01) after defaulting, counted with a loss of 0. Defaults still active at the end of the data, with Actual Loss blank, or sold as reperforming (16) are unresolved, counted, and left out of LGD. Resolution is followed to the end of the data, beyond the outcome window | Measuring LGD only on known outcomes (Credit Risk module); keeping cured defaults that paid off avoids overstating LGD |
| Development and out-of-time samples | Development: loans originated in 2016, with a random hold-out drawn from them (share and seed set in Phase 3). Out-of-time: loans originated in 2017. 2006–2008 and 2018–2019 are used for vintage curves, descriptive rates and PSI against the development sample, never to build or test the score. If the 2016 development sample has fewer than 300 defaults after exclusions, development becomes 2016 and 2017 Q1–Q2 and out-of-time becomes 2017 Q3–Q4. Loans whose window reaches March 2020 (5 originated in 2016 and 80 in 2017) are left out of both samples and kept in descriptive rates. Loans with no performance month inside their window are also left out of both samples and kept in descriptive rates (revision 1.3) | Both samples complete their 24-month window before March 2020, so the out-of-time test is under comparable conditions. The 85 loans were counted in the Phase 1 structural checks (11 December 2026) and left out before any outcome of theirs was computed: their windows run into the pandemic, so they do not meet that condition. 300 defaults gives 20 defaults per candidate variable for up to 15 variables, a judgement from events-per-variable guidance for logistic regression. Fixed before any binning (Credit Risk module). Loans with no window month have an assumed outcome under A-003, not an observed one, so the score is trained and tested only on observed outcomes |
| Minimum segment size | A segment with fewer than 30 defaults or fewer than 300 loans is flagged: its rate is shown but not ranked or compared. Every default rate is reported with its numerator, denominator and a 95% Wilson interval | For low rates, precision depends mainly on the number of defaults: 30 defaults gives a 95% interval of about ±36% of the rate. The loan minimum keeps a segment with no or few defaults from reading as risk-free (0 defaults in 300 loans has a 95% upper bound of about 1.3%) |
| Descriptive bands | Fixed before any rate is computed, the same for every vintage; "Not available" codes form their own band. Credit score: below 620, 620–659, 660–699, 700–739, 740–779, 780 and above. LTV and CLTV: up to 60, 61–70, 71–80, 81–90, 91–95, above 95. DTI: up to 20, 21–30, 31–36, 37–43, 44–50, above 50. Original loan amount: below $100,000, $100,000–199,999, $200,000–299,999, $300,000–399,999, $400,000 and above (nominal). Categorical fields at their documented codes; units 1 against 2–4; borrowers 1 against 2 or more; mortgage insurance none against any. Original interest rate is not banded in Phase 2. Expected order: default rate falls as credit score rises and rises with LTV, CLTV and DTI; no expected order for loan amount or categorical fields | Edges follow common underwriting thresholds (620 credit score, 80 LTV, 36 and 43 DTI) so the tables read as a credit committee reads them, and do not depend on the outcome. Scorecard bins are separate and built on training data only in Phase 4. Interest rate levels differ by vintage, so a rate band would mostly measure the vintage. Loan amounts are not inflation-adjusted (limitation). The expected order is written first so the Phase 2 check against it is honest (Credit Risk module) |

**Blinding:** Only the scope was committed on 10 December 2026. The rules above were committed on 11 December 2026 between 07:32 and 10:31 (Lagos time), before the data was first loaded at 13:15 that day, so before any default rate, delinquency count or loss figure was computed. Revisions 1.1 and 1.2 (Revision History) were made in Phase 1 after loading, once the structural and construction counts had been read and before any default rate was computed. The only data rows viewed before the rules were committed were one origination row and the first monthly performance row (reporting month 200701, delinquency status 00, before the first payment was due) of one 2007 loan, used on 29 October 2026 to check the field count against the July 2026 file layout. The author has not read published default or loss rates for this dataset. The rules are not blind to general knowledge: it is widely known that mortgages originated in 2006–2008 defaulted heavily in the financial crisis, so comparisons between crisis and post-crisis vintages are reported as descriptive, not as tests set up in advance.

---

# Stakeholders

| Stakeholder | Role | Decision Supported | Needs from the Result |
|-------------|------|--------------------|-----------------------|
| Credit policy committee | Owns origination policy | Where to set the cut-off and the refer band | Expected loss rate by risk band; decline, refer and accept shares; default rate among accepted loans |
| Head of credit risk | Accountable for portfolio losses | Whether the score is fit for use | Discrimination, calibration and out-of-time results; population shift; limitations |
| Pricing team | Sets loan pricing | None directly; uses expected loss as an input | Expected loss rate by risk band, stated as a 24-month figure, not a price |
| Underwriting operations | Reviews referred applications | How much review capacity the refer band needs | Share of applications referred |
| Model validation | Independent review of the score | Whether the model can be approved | Development and validation samples, methods, assumptions, reproducible code |

---

# Business Objectives

- Describe how default and loss developed for each origination year, before and after the financial crisis: vintage curves, roll rates, and loss given default on resolved defaults.
- Build an origination scorecard (weight of evidence, information value, logistic regression, points) on 2016 loans and validate it on a random hold-out and on 2017 loans.
- Check calibration before any score is treated as a probability of default, and measure how far other populations differ from the development sample.
- Estimate the expected loss rate of each risk band from real balances and realised losses.
- Set out decline, refer and accept options at candidate cut-offs, with their trade-offs, for the credit policy committee.

---

# Success Criteria

- Every default rate is published with its numerator, denominator, unit and time window, and a 95% Wilson interval; segments under the minimum size are flagged as the Analysis Rules say.
- Every analysis follows the Analysis Rules as committed before any outcome data was computed; any later change is recorded in Revision History and reported with the findings.
- The structural checks behind A-001 to A-004 are completed, and the raw and clean layers reconcile (rows, loans, loan-months, balances), before Phase 2 starts.
- Bins, cut-offs and risk bands are designed on training data only; the score is reported on the random hold-out and the out-of-time sample against the thresholds set in Phase 3, whether it passes or fails, and the minimum-defaults fallback is applied as written.
- The calibration guardrail is applied as written, and expected loss is computed only from real balances and realised losses.
- No loan-level rows, or scores from which loan-level data could be recreated, are published; published outputs are aggregated.
- Every notebook runs from a fresh kernel, every figure in the write-up is found in the outputs, and no finding uses causal language; risk tiers built by looking at who defaulted are described as past default, and predictions are claimed only from held-out results.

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

- [x] README
- [x] Executive Summary
- [x] SQL Scripts
- [x] Python Notebooks
- [x] Dashboard
- [x] Presentation
- [x] Data Dictionary
- [x] Cleaning Log
- [x] Assumption Register
- [x] Project Glossary

---

# Available Data

| Dataset | Source | Publisher/uploader | Refresh Frequency | Status |
|----------|--------|--------------------|-------------------|--------|
| Freddie Mac Single-Family Loan-Level Dataset, sample files: one origination file and one monthly performance file per origination year, 2006–2008 and 2016–2019 (14 pipe-delimited text files with no header row; July 2026 file layout) | [Freddie Mac Single-Family Loan-Level Dataset](https://www.freddiemac.com/research/datasets/sf-loanlevel-dataset), sample files (free registration) | Freddie Mac | Updated with each release; the user guide describes it as a living dataset that may be corrected. This project uses the copy downloaded on 29 October 2026 | Downloaded 29 October 2026. Terms: personal or internal use; code and aggregated results may be published, no loan-level data or anything it can be recreated from. SHA-256 checked by `new_project.py` on 10 December 2026 against `data/raw/SHA256SUMS.txt`; the files are linked into `data/raw/` and not committed |

**Money fields:** original UPB; Current Actual UPB, interest-bearing UPB and deferred (non-interest-bearing) UPB each month; Zero Balance Removal UPB; and, at property disposition, delinquent accrued interest, net sale proceeds, MI and non-MI recoveries, expenses (legal, maintenance, taxes and insurance, miscellaneous) and Actual Loss (filled for Zero Balance Codes 02, 03, 09 and 15). Modification costs are disclosed separately. A mortgage has no credit limit, so exposure is the balance. Expected loss can therefore be computed from real balances and losses (Analysis Rules: EAD, LGD, Resolved default). Field list from the July 2026 user guide; Phase 1 confirms each field is populated as documented.

---

# Planned Analytical Approach

- **Phase 1:** Load the 14 files into DuckDB as text, check checksums, field counts and date parsing, run the structural checks behind A-001 to A-004, treat coded and missing values, and build loan-level and loan-month clean tables that reconcile to the raw layer.
- **Phase 2:** Describe the portfolio: 24-month default rates by vintage and band with intervals, vintage default curves, roll rates, the forbearance rule's effect, and losses on resolved defaults.
- **Phase 3:** Choose the scorecard, validation, LGD and expected loss methods and the cut-off criterion before any model is fitted, and record the alternatives not used.
- **Phase 4:** Split first; build the scorecard on 2016 training loans; validate on the random hold-out and 2017 loans (discrimination, calibration, PSI); estimate LGD, EAD and expected loss by risk band; set out cut-off options; run sensitivity checks.
- **Phase 5:** Write the executive summary first, then the README, Tableau dashboard, project page and presentation notes from it, with aggregated results only.

---

# Planned Success Metrics

| Metric | Business Meaning | Notes |
|---------|------------------|-------|
| 24-month default rate (primary) | Share of loans that default within 24 months of their first payment | Definition: Analysis Rules (Default; Observation point and outcome window) |
| Expected loss rate by risk band (primary) | Expected credit loss per dollar lent in each risk band; what the cut-off acts on | An input to pricing, not a price; method set in Phase 3 |
| Cumulative vintage default rate (secondary) | How defaults build up month by month after first payment, for each vintage | Months a vintage has not reached are left blank, not zero |
| Roll rates (secondary) | Share of loans moving between arrears buckets from one month to the next | Buckets set in Phase 2 |
| LGD (secondary) | Share of the balance at default that is lost, on resolved defaults | Definition: Analysis Rules (LGD; Resolved default) |
| AUC and Gini (secondary) | How well the score ranks loans that defaulted above loans that did not | Gini = 2 × AUC − 1 |
| KS (secondary) | Largest gap between the score distributions of defaulted and non-defaulted loans | Reported with AUC, not instead of it |
| Decline, refer and accept shares at the cut-off; default rate among accepted loans (secondary) | How many applications the cut-off would turn away or refer, and the risk of those it accepts | Cut-off set in Phase 4 on training data |
| Calibration (guardrail) | Predicted against observed default rate by score band | A score is not called a probability of default unless calibration holds |
| PSI (guardrail) | Shift in the distribution of the score or a field against the development sample | Out-of-time results are read with their PSI; thresholds set in Phase 3 |
| EAD (supporting) | Balance owed in the first default month | Definition: Analysis Rules (EAD) |
| Late-payment rate, ever 60+ days (supporting) | Share of loans 60 or more days late at least once in the window | Kept separate from the default rate (Credit Risk module) |

## 24-month default rate (primary)

| Question | Answer |
|----------|--------|
| What is measured? | The share of loans that meet the Default rule within their outcome window |
| Why does it matter? | It is what the probability-of-default score predicts, and the basic measure of credit quality by vintage and segment |
| How is it calculated? | Loans with a default in their window ÷ loans in the population whose window is fully observed, with a 95% Wilson interval. Loans that end early without defaulting stay in the denominator as not defaulted |
| What is one unit? | One loan (`loan_id`) |
| What is the denominator? | Loans in the population after the exclusions in Analysis Rules, whose 24-month window is fully observed (A-002) |
| Over what time window? | From the loan's First Payment Date to 23 months after it, inclusive |
| In what units or currency? | Percentage of loans |
| What assumptions exist? | Delinquency status during forbearance (A-001); data reaching every 2019 window (A-002); no default in months before acquisition (A-003); few modifications before 90+ days (A-004) |
| What are the limitations? | Counts loans, not borrowers; covers loans Freddie Mac acquired only; forbearance flags exist only from January 2014; months with status XX count toward neither outcome |
| How will decisions change? | Bands and segments with a higher rate are candidates for decline or referral; differences between vintages are described, not attributed to a cause |

## Expected loss rate by risk band (primary)

| Question | Answer |
|----------|--------|
| What is measured? | Expected credit loss on the loans in a risk band, as a percentage of their original balance |
| Why does it matter? | The cut-off is set on the loss a band is expected to cause, not only on how often it defaults; reported as an input to pricing, not a price |
| How is it calculated? | Probability of default for the band × LGD × EAD, divided by the band's total original balance. How LGD and EAD are applied to loans at origination is set in Phase 3 (LGD, EAD and expected loss method) |
| What is one unit? | One risk band of the scorecard |
| What is the denominator? | Total original balance of the loans in the band |
| Over what time window? | Default within the 24-month outcome window; losses followed to resolution |
| In what units or currency? | Percentage of original balance (US dollars lost per $100 lent) |
| What assumptions exist? | The score is calibrated (calibration guardrail); LGD measured on resolved defaults applies to the band's loans (to be registered in Phase 3) |
| What are the limitations? | A 24-month expected loss, not a lifetime one; Actual Loss excludes modification costs; unresolved defaults are left out of LGD; amounts are nominal |
| How will decisions change? | Bands above the cut-off criterion set in Phase 3 are declined or referred |

## Cumulative vintage default rate (secondary)

| Question | Answer |
|----------|--------|
| What is measured? | For each vintage, the share of its loans that have defaulted by each month after First Payment Date |
| Why does it matter? | Shows how fast defaults build up and whether a vintage performs worse than another at the same age |
| How is it calculated? | For vintage v and month m: loans whose first default month is at or before month m ÷ loans in the vintage's population. Loans that end early without defaulting stay in the denominator |
| What is one unit? | One loan, grouped by vintage (origination year) |
| What is the denominator? | Loans in the vintage after the exclusions in Analysis Rules |
| Over what time window? | Months 1 to 24 after First Payment Date, matching the outcome window; months a vintage has not reached are left blank |
| In what units or currency? | Percentage of loans |
| What assumptions exist? | As for the 24-month default rate (A-001 to A-004) |
| What are the limitations? | Vintages differ in borrower mix and in the economy they lived through; differences are described, not attributed to a cause |
| How will decisions change? | Context for the out-of-time test and for which vintages are comparable; a vintage running above earlier ones at the same age is flagged |

## Roll rates (secondary)

| Question | Answer |
|----------|--------|
| What is measured? | The share of loans in an arrears bucket in one month that are in each bucket, or have left the data, the next month |
| Why does it matter? | Shows how delinquency progresses and cures, and where loans move toward default |
| How is it calculated? | For each pair of consecutive reporting months: loans in bucket i in month t and in bucket j in month t + 1 ÷ loans in bucket i in month t. Leaving the data (payoff, sale, credit event) is its own column. Buckets and the periods covered are set in Phase 2 |
| What is one unit? | One loan-month transition |
| What is the denominator? | Loans in bucket i in month t |
| Over what time window? | Consecutive reporting months; the periods covered are set in Phase 2 |
| In what units or currency? | Percentage of loans in the starting bucket |
| What assumptions exist? | Delinquency status during forbearance (A-001) |
| What are the limitations? | Months with status XX have no bucket; Freddie Mac changed its accounting cycle in May 2019 and October 2025 (user guide), which may move transitions at those dates |
| How will decisions change? | Shows where loans cure or roll forward; context for the default definition and the vintage curves |

## LGD (secondary)

| Question | Answer |
|----------|--------|
| What is measured? | The share of the balance at default that is lost, on resolved defaults |
| Why does it matter? | The second component of expected loss: two bands with the same default rate can lose very different amounts |
| How is it calculated? | Exposure-weighted: sum of Actual Loss ÷ sum of EAD over resolved defaults. The average of loan-level LGD (Actual Loss ÷ EAD per loan) is reported beside it |
| What is one unit? | One resolved default |
| What is the denominator? | EAD of resolved defaults |
| Over what time window? | Defaults within the 24-month outcome window; losses followed to the end of the data |
| In what units or currency? | Percentage of EAD |
| What assumptions exist? | Resolved defaults represent unresolved ones (A-005) |
| What are the limitations? | Excludes modification costs; most resolved losses may come from the 2006–2008 vintages; loan-level values below 0 or above 100% are counted in Phase 1, not removed |
| How will decisions change? | Feeds the expected loss rate by risk band, and so the cut-off |

## AUC and Gini (secondary)

| Question | Answer |
|----------|--------|
| What is measured? | AUC: the probability that a loan that defaulted has a riskier score than a loan that did not. Gini = 2 × AUC − 1 |
| Why does it matter? | The standard measure of whether a scorecard separates risk |
| How is it calculated? | From the ROC curve of the score against the 24-month default flag, on the random hold-out and the out-of-time sample separately, with the interval set in the Phase 3 validation plan |
| What is one unit? | One scored loan |
| What is the denominator? | All pairs of one defaulted and one non-defaulted loan in the sample |
| Over what time window? | Default within the 24-month outcome window; samples as in Analysis Rules |
| In what units or currency? | AUC from 0.5 (no separation) to 1; Gini from 0 to 1 |
| What assumptions exist? | The out-of-time sample is comparable to development (PSI guardrail) |
| What are the limitations? | Measures ranking only, not whether predicted rates are right (calibration); wide intervals when defaults are few |
| How will decisions change? | Whether the score is fit to set a cut-off; what counts as acceptable is set with the Phase 3 validation plan |

## KS (secondary)

| Question | Answer |
|----------|--------|
| What is measured? | The largest gap between the cumulative score distributions of defaulted and non-defaulted loans |
| Why does it matter? | A common scorecard validation measure that shows where along the score separation is greatest |
| How is it calculated? | Maximum over all scores of the difference between the share of defaulted loans and the share of non-defaulted loans scoring at or below that score; on the random hold-out and the out-of-time sample |
| What is one unit? | One scored loan |
| What is the denominator? | Defaulted and non-defaulted loans, each for its own cumulative distribution |
| Over what time window? | As for AUC and Gini |
| In what units or currency? | Percentage points, 0 to 100 |
| What assumptions exist? | As for AUC and Gini |
| What are the limitations? | Describes one point of the distribution, which need not be the cut-off; reported with AUC, not instead of it |
| How will decisions change? | Supports the judgement on whether the score is fit to set a cut-off, with the threshold set in Phase 3 |

## Decline, refer and accept shares at the cut-off; default rate among accepted loans (secondary)

| Question | Answer |
|----------|--------|
| What is measured? | The share of scored loans falling in the decline, refer and accept bands at the chosen cut-off, and the 24-month default rate of the loans accepted |
| Why does it matter? | Shows what the cut-off costs in lending turned away or sent for review, against the risk it removes |
| How is it calculated? | Loans in each band ÷ loans scored; defaults among accepted loans ÷ accepted loans, with a 95% Wilson interval. On the random hold-out and the out-of-time sample |
| What is one unit? | One scored loan |
| What is the denominator? | Loans scored in the sample; accepted loans for the accepted default rate |
| Over what time window? | Default within the 24-month outcome window |
| In what units or currency? | Percentage of loans |
| What assumptions exist? | Loans Freddie Mac acquired stand in for the applications a lender would score |
| What are the limitations? | Shares are of acquired loans, not applications (no declined applications in the data); the result of a manual review for referred loans is not modelled |
| How will decisions change? | Sets out the trade-off from which the cut-off and refer band are chosen in Phase 4 |

## Calibration (guardrail)

| Question | Answer |
|----------|--------|
| What is measured? | Whether the default rates the score predicts match the rates observed |
| Why does it matter? | A score can rank loans well and still be wrong about the level of risk; expected loss needs the level to be right |
| How is it calculated? | By score band: the mean predicted probability against the observed default rate with its 95% Wilson interval, on the random hold-out and the out-of-time sample. The test and the pass criterion are set in the Phase 3 validation plan |
| What is one unit? | One score band |
| What is the denominator? | Loans in the band |
| Over what time window? | Default within the 24-month outcome window |
| In what units or currency? | Percentage of loans |
| What assumptions exist? | Depends on how the logistic regression is fitted (class weighting is decided in Phase 3) |
| What are the limitations? | Calibration on 2016 loans may not hold for loans made in different conditions |
| How will decisions change? | If calibration does not hold, the score is not called a probability of default, and the expected loss rate is not computed from it until it is recalibrated by the method set in Phase 3 |

## PSI (guardrail)

| Question | Answer |
|----------|--------|
| What is measured? | How far the distribution of the score, or of an origination field, has shifted between the development sample and another sample |
| Why does it matter? | An out-of-time result means little without knowing how different the population was; it also shows how far crisis-era lending differed |
| How is it calculated? | Sum over bands of (comparison share − development share) × ln(comparison share ÷ development share), using bands fixed on the development sample. The treatment of empty bands and the thresholds are set in Phase 3 |
| What is one unit? | One band of the score or field |
| What is the denominator? | Loans in each sample |
| Over what time window? | At origination; no outcome is needed |
| In what units or currency? | An index with no unit; commonly read against 0.1 and 0.25 |
| What assumptions exist? | The same band edges are used in every sample |
| What are the limitations? | Depends on the number of bands; shows that the population changed, not whether the score's performance changed |
| How will decisions change? | Out-of-time results are read with their PSI; crisis against post-crisis vintages is reported as population shift, not as a test of the score (Scope) |

## EAD (supporting)

| Question | Answer |
|----------|--------|
| What is measured? | The balance owed when a loan defaults |
| Why does it matter? | The third component of expected loss: the dollars at risk |
| How is it calculated? | As defined in Analysis Rules (EAD) |
| What is one unit? | One defaulted loan |
| What is the denominator? | None; reported as a total and as a share of original balance |
| Over what time window? | The loan's first default month within the outcome window |
| In what units or currency? | US dollars (nominal); share of original balance |
| What assumptions exist? | Current Actual UPB and Zero Balance Removal UPB are populated as documented (Phase 1) |
| What are the limitations? | Rounded to the nearest $1,000 in the first six months; includes any deferred balance after a modification |
| How will decisions change? | Feeds the expected loss rate by risk band |

## Late-payment rate, ever 60+ days (supporting)

| Question | Answer |
|----------|--------|
| What is measured? | The share of loans that were 60 or more days delinquent (status 02 or higher, or RA) at least once in their outcome window |
| Why does it matter? | An earlier stress signal than default, showing how many loans reached serious arrears whether or not they went on to default |
| How is it calculated? | Loans with at least one such month in the window ÷ loans in the population whose window is fully observed. Months flagged for forbearance or disaster do not count, as in the Default rule |
| What is one unit? | One loan |
| What is the denominator? | As for the 24-month default rate |
| Over what time window? | As for the 24-month default rate |
| In what units or currency? | Percentage of loans |
| What assumptions exist? | As for the 24-month default rate (A-001 to A-004) |
| What are the limitations? | Includes loans that cured; not a default rate and never used as the target (Credit Risk module) |
| How will decisions change? | Describes stress in each vintage and band beside the default rate; does not set the cut-off |

---

# Known Risks

| Risk | Potential Impact | Mitigation |
|------|------------------|------------|
| Few defaults in the 2016 development sample | An unstable score with wide intervals | Minimum-defaults fallback (Analysis Rules); every result reported with its interval |
| 2020–21 forbearance in the 2018–2019 vintages | Relief-programme arrears read as credit risk | Forbearance and disaster months rule; reclassified loans counted in Phase 2; development and out-of-time samples complete before March 2020 |
| LGD measured mostly on crisis-era resolutions | Loss severity that does not fit post-crisis loans | LGD reported by vintage; A-005; limitation stated with expected loss |
| Performance data ending before every 2019 window is complete | A smaller latest vintage | Checked in Phase 1 (A-002); incomplete windows counted and handled |
| Fields recorded after origination used as predictors | An optimistic score that could not be used at origination | Predictors limited to origination fields (Analysis Rules); leakage list in Phase 1 |
| Bins or cut-offs designed with sight of test data | Optimistic validation results | Split before any design; bins and cut-offs built on training data only |
| Publishing data the terms do not allow | A breach of the dataset terms | Aggregated outputs only; no loan-level rows or scores in outputs/, the workbook or any page; checked before publication |

---

# Constraints

- Dataset terms: personal or internal use; code and aggregated results may be published, but no loan-level data or anything it can be recreated from.
- Coverage: a random sample of 50,000 loans per origination year for 2006–2008 and 2016–2019 only; no 2009–2015 loans.
- No borrower identifier, no declined applications, no macroeconomic series, and no funding or operating costs.
- Freddie Mac's Standard Dataset only: fully amortising fixed-rate loans, full documentation, no government programmes.
- Dashboard on Tableau Public, which is public by design, so its data source must be aggregated.

---

# Initial Assumptions

| Assumption | Reason | Validation Planned |
|------------|--------|--------------------|
| Delinquency status keeps rising during forbearance (A-001) | Status is counted from the last paid instalment; the guide does not say how forbearance months are reported | Phase 1: status in months flagged F |
| Performance data reaches every 2019 window (A-002) | The guide text read does not state the last reporting period | Phase 1: last reporting period against each loan's window end |
| No default in months before acquisition (A-003) | Performance records start at acquisition | Phase 1: loans whose first record is later than First Payment Date |
| Few modifications before 90+ days (A-004) | A modification is not a default under the Default rule | Phase 1: modified loans with no earlier 90+ month |
| Resolved defaults represent unresolved ones (A-005) | LGD can only be measured on resolved defaults | Phase 2: unresolved defaults counted by vintage |

This table is the Phase 0 snapshot. Validation results are tracked in [docs/assumption_register.md](docs/assumption_register.md).

---

# Dependencies

- [x] Freddie Mac sample files downloaded, with SOURCE.txt and SHA256SUMS.txt (checksums verified by new_project.py on 10 December 2026)
- [x] Private GitHub repository created
- [x] Python environment with DuckDB installed from requirements.txt
- [x] Tableau Public account

---

# Planned Workflow

- [x] Phase 0 — Scoping & Project Setup
- [x] Phase 1 — Data Loading, Cleaning & Exploration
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
| 2026-12-11 | 1.1 | After the Phase 1 structural checks, before any default rate was computed: a termination is dated by its record's reporting month (Default); 85 loans whose window reaches March 2020 are left out of the development and out-of-time samples. |
| 2026-12-11 | 1.2 | After the clean layer was first built and its construction counts were read, before any default rate was computed: when a default month's balance is reported as 0, EAD is the previous month's balance (EAD; 129 defaults). |
| 2026-12-12 | 1.3 | In Phase 3, after the Phase 2 results and before any binning or model: loans with no performance month inside their window (first reported after the window ended, or with records only before the First Payment Date) are left out of the development and out-of-time samples and kept in descriptive rates (Development and out-of-time samples). These loans have no observed window outcome, so the change cannot draw on one. |
