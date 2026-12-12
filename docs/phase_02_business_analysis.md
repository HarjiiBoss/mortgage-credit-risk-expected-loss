# Phase 2 — Business Analysis

Phase 2 describes the portfolio and its outcomes: default rates by vintage and by origination band, vintage curves, roll rates, late payments, and losses on resolved defaults. The business question, metrics and analysis rules are in [PROJECT_INFO.md](../PROJECT_INFO.md). All results here are descriptive: they record what the data shows and do not test whether differences are larger than chance would produce, which is Phase 4. Band tables cover the crisis (2006–2008) and post-crisis descriptive (2018–2019) vintages only; the development and out-of-time samples (2016–2017) appear at vintage level, so no default rate by predictor is seen on them before the scorecard bins are built in Phase 4.

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Complete |
| Started | 2026-12-11 |
| Completed | 2026-12-11 |
| Owner | Taofeek Salami |
| Branch | `phase-2-business-analysis` |

---

# Work Done

All queries run against the clean layer (`clean_loans`, `clean_performance`) built in Phase 1. Output tables from Phase 2 on carry the phase prefix (`p2_`, then `p3_`, `p4_`); the merged Phase 1 tables keep their names without one, and charts stay `chart_NN_<name>.png`.

| Step | Query | Notebook | Purpose |
|------|-------|----------|---------|
| 2.2 Portfolio overview | `sql/02_business_analysis.sql` steps 1–2 | `03_business_analysis.ipynb` | Loans, code 96 loans left out, Relief Refinance loans, original balance and medians of the main origination fields by vintage; no outcome (`p2_overview.csv`). Loans plus code 96 loans give 50,000 per vintage, and loans by sample match `sample_counts.csv` from Phase 1 |
| 2.3 Default rates by vintage and band | `sql/02_business_analysis.sql` steps 3–4 | `03_business_analysis.ipynb` | 24-month default rate with defaults, loans, 95% Wilson interval and small-segment flag, by vintage and by band and era, and the expected-order check (`p2_default_by_vintage.csv`, `p2_default_by_band.csv`, `p2_default_by_band_vintage.csv`, `p2_expected_order.csv`) |
| 2.4 Vintage curves | `sql/02_business_analysis.sql` step 5 | `03_business_analysis.ipynb` | Cumulative default rate by month since First Payment Date (months 1–24) for each vintage, drawn in two panels in the notebook (`p2_vintage_curves.csv`). Checked: no default falls outside months 1–24, and month 24 equals each vintage's 24-month default count |
| 2.5 Roll rates | `sql/02_business_analysis.sql` step 6 | `03_business_analysis.ipynb` | Month-to-month transitions between arrears buckets and exits inside the outcome window, one matrix per era (`p2_roll_rates.csv`), with the transitions left out by era (`p2_roll_rate_checks.csv`). Checked: every transition is used or counted as left out, and each row's transitions add up to its total |
| 2.6 Late-payment rate | `sql/02_business_analysis.sql` step 7 | `03_business_analysis.ipynb` | Share of loans 60 or more days delinquent at least once in the window, forbearance and disaster months not counted, by vintage with 95% Wilson intervals (`p2_late_payment_by_vintage.csv`). Loans with no window month counted by vintage (`p2_no_window_loans.csv`) |
| 2.7 Forbearance rule effect | `sql/02_business_analysis.sql` step 7 | `03_business_analysis.ipynb` | Default rule recomputed as if forbearance and disaster months counted, against the rule as set, by vintage (`p2_forbearance_effect.csv`). Checked: loan and default counts match step 2.3, and defaults without the rule equal defaults with it plus the loans reclassified |
| 2.8 Losses on resolved defaults | `sql/02_business_analysis.sql` step 8 | `03_business_analysis.ipynb` | Resolved and unresolved defaults by how they ended, EAD and Actual Loss on resolved defaults, and LGD uncapped (exposure-weighted, medians, counts below 0 and above 1), by vintage (`p2_losses_by_vintage.csv`). Checked: defaults match step 2.3, resolved plus unresolved equals defaults, and every resolved default has an LGD |
| 2.9 Extreme values and plausibility checks | `sql/02_business_analysis.sql` step 9 | `03_business_analysis.ipynb` | Spread of LGD by era for credit-event resolutions, and the cases above 1 against the rest (`p2_lgd_distribution.csv`); loans reported in each month 1–24 by vintage (`p2_loans_by_month.csv`). A final cell re-reads the saved outputs and asserts twelve checks: loans and defaults agree across tables, each band field adds to its era and vintage totals, intervals contain their rates, roll-rate rows sum to 100%, curves never fall and end at the vintage's defaults, resolved loss stays within resolved EAD, and every vintage reports loans in all 24 months. All pass; the largest month-to-month change in loans reported is 4.46% (2019, month 16) |

---

# Findings

## 1. Default rates by vintage

| Vintage | Era | Defaults | Loans | Default rate | 95% interval |
|---------|-----|---------:|------:|-------------:|-------------:|
| 2006 | crisis | 901 | 49,772 | 1.81% | 1.70–1.93% |
| 2007 | crisis | 2,212 | 49,484 | 4.47% | 4.29–4.66% |
| 2008 | crisis | 1,757 | 49,620 | 3.54% | 3.38–3.71% |
| 2016 | modelling vintages | 248 | 49,937 | 0.50% | 0.44–0.56% |
| 2017 | modelling vintages | 316 | 49,895 | 0.63% | 0.57–0.71% |
| 2018 | post-crisis, descriptive | 295 | 49,883 | 0.59% | 0.53–0.66% |
| 2019 | post-crisis, descriptive | 264 | 49,877 | 0.53% | 0.47–0.60% |

The 2007 vintage has the highest 24-month default rate, 4.47% (2,212 of 49,484 loans). The four later vintages lie between 0.50% and 0.63%, and every crisis interval lies above every later one. Vintage figures cover the whole analysis population, including Relief Refinance and pandemic-window loans, so the 2016 count (248) is 35 higher than the 213 defaults among the 2016 development loans. Source: `p2_default_by_vintage.csv`.

**Vintage curves.** Cumulative default rate (%) by month since First Payment Date:

| Vintage | Month 6 | Month 12 | Month 18 | Month 24 |
|---------|--------:|---------:|---------:|---------:|
| 2006 | 0.102 | 0.460 | 0.972 | 1.810 |
| 2007 | 0.240 | 0.992 | 2.445 | 4.470 |
| 2008 | 0.318 | 1.163 | 2.390 | 3.541 |
| 2016 | 0.020 | 0.106 | 0.280 | 0.497 |
| 2017 | 0.060 | 0.230 | 0.413 | 0.633 |
| 2018 | 0.034 | 0.196 | 0.405 | 0.591 |
| 2019 | 0.086 | 0.196 | 0.363 | 0.529 |

- Almost no defaults fall in months 1–2: one or two loans in each crisis vintage, none in the later vintages.
- The 2008 curve lies above the 2007 curve up to month 17 (2.175% against 2.160%); from month 18 the 2007 curve is higher and ends at 4.470% against 3.541%.
- Among the later vintages, 2019 has the highest cumulative rate from month 3 to month 8, and 2017 from month 10 to month 24 except month 17, when 2018 is higher (0.385% against 0.377%). 2016 has the lowest rate from month 5 to month 24.
- Every 2019 loan's window includes months from March 2020 onwards; the curves describe the vintages and do not separate the effect of the period from the effect of the loans.

Source: `p2_vintage_curves.csv`.

## 2. Default rates by band

Source: `p2_default_by_band.csv` (by era) and `p2_expected_order.csv`. Flagged segments are shown in the outputs but not compared.

- **Credit score:** the default rate falls at every step in both eras. Crisis: 12.77% below 620 (633 of 4,957) to 0.57% at 780 and above (201 of 35,026). Post-crisis: 2.09% at 620–659 (83 of 3,977) to 0.18% at 780 and above (54 of 29,810); the band below 620 is flagged (5 defaults in 120 loans).
- **LTV and CLTV:** the default rate rises from the lowest to the highest band in both eras. Crisis LTV: 1.24% up to 60 (463 of 37,292) to 9.96% above 95 (288 of 2,893). Post-crisis LTV: 0.45% up to 60 (80 of 17,828) to 1.12% above 95 (53 of 4,726). In the post-crisis vintages the rate at 71–80 is lower than at 61–70, for LTV (0.45% against 0.48%) and CLTV (0.43% against 0.49%); neither band is flagged and the intervals overlap, so the data does not separate these two bands. The pair is recorded, not smoothed.
- **DTI:** the default rate rises at every step in both eras. Crisis: 1.26% up to 20 (197 of 15,575) to 5.54% above 50 (1,075 of 19,387). Post-crisis: 0.39% at 21–30 (85 of 21,725) to 0.78% at 44–50 (183 of 23,521); the band up to 20 is flagged (28 defaults). No 2018–2019 loan has a DTI above 50.
- **Other fields (no expected order):** loans with mortgage insurance default at a higher rate than loans without, 6.88% against 2.55% in the crisis vintages and 0.77% against 0.46% post-crisis, an association only. Channel code T holds 65,235 crisis loans and none in 2018–2019.
- **Expected-order check:** all 20 neighbouring pairs in the crisis vintages and 17 of 19 post-crisis are in the expected order; the two exceptions are the LTV and CLTV pairs above. "Not available" bands are left out of the check.

## 3. Roll rates

Share of loans in each bucket in month $t$ that are in each state in month $t+1$, months 1–24 of the window. Selected cells (full matrices in `p2_roll_rates.csv`):

| From | To | Crisis | Modelling vintages | Post-crisis |
|------|----|-------:|-------------------:|------------:|
| 30 | Current (cure) | 39.02% | 55.38% | 57.73% |
| 30 | 60 | 20.29% | 10.06% | 10.97% |
| 60 | 90 | 46.43% | 31.66% | 31.88% |
| 90 | Current (cure) | 6.60% | 12.22% | 15.73% |
| 90 | 120+ | 68.80% | 52.63% | 54.24% |
| 120+ | 120+ | 90.33% | 82.81% | 84.89% |
| 90, loan-months in the row | | 5,881 | 589 | 483 |

- In every era, more than half of the loans at 90 days are at 120+ the next month, and at most 15.73% return to current. A 30-day loan is far more likely to cure: 39.02% in the crisis vintages and more than 55% in the later ones.
- Loans in the crisis vintages roll forward more and cure less at every stage than loans in the later vintages.
- Credit events within the window are rare: the highest monthly rate is 3.83%, from 120+ in the crisis vintages.
- Transitions left out because either month is a forbearance or disaster month: none in the crisis vintages, 3,310 of 2,149,621 in the modelling vintages and 36,290 of 1,874,121 post-crisis. Seven crisis transitions have no record for the next calendar month and are left out.

Source: `p2_roll_rates.csv`, `p2_roll_rate_checks.csv`.

## 4. Late-payment rate (ever 60+ days)

This is not a default rate: it counts loans that reached 60 or more days delinquent in the window, including those that cured.

| Vintage | Late 60+ | Loans | Late-payment rate | 95% interval | Late 60+, not defaulted |
|---------|---------:|------:|------------------:|-------------:|------------------------:|
| 2006 | 1,589 | 49,772 | 3.19% | 3.04–3.35% | 688 |
| 2007 | 3,135 | 49,484 | 6.34% | 6.12–6.55% | 925 |
| 2008 | 2,426 | 49,620 | 4.89% | 4.70–5.08% | 670 |
| 2016 | 483 | 49,937 | 0.97% | 0.89–1.06% | 235 |
| 2017 | 617 | 49,895 | 1.24% | 1.14–1.34% | 301 |
| 2018 | 563 | 49,883 | 1.13% | 1.04–1.23% | 268 |
| 2019 | 473 | 49,877 | 0.95% | 0.87–1.04% | 209 |

- In every vintage the late-payment rate is about 1.4 to 2.0 times the 24-month default rate; the difference is loans that reached 60+ days and did not default in the window.
- Three crisis defaults (2 in 2007, 1 in 2008) never reached 60+ days; they defaulted through a termination code.

Source: `p2_late_payment_by_vintage.csv`.

## 5. Effect of the forbearance rule

The Default rule does not count forbearance and disaster months toward the 90+ condition. Recomputed as if those months counted:

| Vintage | Defaults with the rule | Defaults without it | Loans reclassified as not defaulted | Defaults moved to a later month | Rate with / without |
|---------|-----------------------:|--------------------:|------------------------------------:|--------------------------------:|--------------------:|
| 2006–2008 | 4,870 | 4,870 | 0 | 0 | unchanged |
| 2016 | 248 | 326 | 78 | 52 | 0.50% / 0.65% |
| 2017 | 316 | 391 | 75 | 54 | 0.63% / 0.78% |
| 2018 | 295 | 1,257 | 962 | 44 | 0.59% / 2.52% |
| 2019 | 264 | 2,269 | 2,005 | 117 | 0.53% / 4.55% |

- The rule changes no crisis-vintage outcome: forbearance flags exist only from January 2014 (dataset documentation).
- For 2018 and 2019 the rule separates default rates of 0.59% and 0.53% from 2.52% and 4.55%; with the rule, both are within 0.1 percentage points of the 2016–2017 rates. The 2018–2019 rates are read together with this table.

Source: `p2_forbearance_effect.csv`.

## 6. Losses on resolved defaults

LGD is Actual Loss ÷ EAD on resolved defaults, reported uncapped; defaults that paid off count with a loss of 0. Resolution is followed to the end of the data (June 2026).

| Vintage | Defaults | Resolved | of which paid off | Unresolved | EAD resolved ($m) | Loss resolved ($m) | LGD, exposure-weighted | Median LGD, credit events | LGD below 0 / above 1 |
|---------|---------:|---------:|------------------:|-----------:|------------------:|-------------------:|-----------------------:|--------------------------:|----------------------:|
| 2006 | 901 | 726 | 200 | 175 | 130.79 | 53.38 | 40.81% | 56.00% | 9 / 47 |
| 2007 | 2,212 | 1,670 | 417 | 542 | 325.89 | 132.31 | 40.60% | 56.42% | 25 / 111 |
| 2008 | 1,757 | 1,339 | 491 | 418 | 293.91 | 95.34 | 32.44% | 53.42% | 21 / 105 |
| 2016 | 248 | 170 | 132 | 78 | 34.00 | 1.00 | 2.95% | 12.00% | 4 / 0 |
| 2017 | 316 | 196 | 152 | 120 | 39.11 | 1.26 | 3.23% | 11.65% | 5 / 4 |
| 2018 | 295 | 176 | 144 | 119 | 37.05 | 0.80 | 2.15% | 15.17% | 2 / 1 |
| 2019 | 264 | 151 | 128 | 113 | 35.27 | 0.47 | 1.32% | 11.98% | 4 / 0 |

- Most resolved crisis defaults ended in a credit event (526 of 726 in 2006, 1,253 of 1,670 in 2007, 848 of 1,339 in 2008); most resolved later defaults paid off (128 to 152 per vintage). The exposure-weighted LGD follows that mix: 32.44% to 40.81% for the crisis vintages, 1.32% to 3.23% for the later ones.
- Where a default ended in a credit event, the median LGD is 53.42% to 56.42% in the crisis vintages and 11.65% to 15.17% in the later ones.
- 57% to 81% of defaults per vintage are resolved. Unresolved defaults are still active (18 to 100 per vintage), sold as reperforming (12 to 261) or ended in a credit event with Actual Loss blank (1 to 219); none ended any other way. The share resolved falls from 80.6% (2006) to 57.2% (2019).
- LGD above 1 occurs 47 to 111 times per crisis vintage and 0 to 4 times per later vintage; below 0, 2 to 25 times per vintage. All are kept; the cap rule is set at step 3.4.
- The four later vintages together hold 137 credit-event resolutions (38, 44, 32 and 23 for 2016 to 2019).

Source: `p2_losses_by_vintage.csv`.

**Extreme loss severity.** LGD for defaults resolved through a credit event, by era:

| Era | Resolutions | 5th pct | Median | 95th pct | Min / max | Above 1 |
|-----|------------:|--------:|-------:|---------:|----------:|--------:|
| Crisis | 2,627 | 4.02% | 55.58% | 111.42% | −31.16% / 240.18% | 263 |
| Modelling vintages | 82 | −1.39% | 11.65% | 82.39% | −10.79% / 110.69% | 4 |
| Post-crisis | 55 | −2.07% | 13.84% | 58.87% | −32.98% / 134.46% | 1 |

- In the crisis vintages, loans with LGD above 1 have a smaller median EAD than the rest ($125,781 against $189,556). On their final record, expenses and unpaid interest are larger shares of EAD (medians 18.64% and 19.44%, against 7.42% and 9.40%), and net sale proceeds a smaller share (19.66% against 60.25% in absolute value; the field is reported negative).
- These are medians: a typical case above 1 has a smaller balance, and costs and unpaid interest that are larger relative to it, than a typical case at or below 1. They describe the cases; they do not show why each one exceeded 1. The cap rule is set at step 3.4.

Source: `p2_lgd_distribution.csv`.
---

# Charts

No chart is saved in Phase 2. The vintage curves are drawn in `03_business_analysis.ipynb` from `p2_vintage_curves.csv` to read the data. Three charts are carried to the Phase 5 report-charts notebook, each drawn from a saved `p2_` table, with its `docs/charts.md` row added then:

| Chart | Finding |
|-------|---------|
| Vintage curves, crisis and later vintages in two panels (`p2_vintage_curves.csv`) | How defaults build up over months 1–24, and how far the crisis vintages sit above the later ones |
| Default rate by credit-score band, crisis against post-crisis, with intervals (`p2_default_by_band.csv`) | The default rate falls at every step of credit score in both eras |
| Default rate with and without the forbearance rule, 2016–2019 (`p2_forbearance_effect.csv`) | The post-crisis default rates depend on the forbearance rule |

---

# Initial Recommendations

- Credit score, LTV, CLTV and DTI order the default rate in the expected direction in both eras (2.3); they are the first candidates for the scorecard, to be binned on training data in Phase 4.
- The roll rates support 90+ days as the default point: at most 15.73% of loans at 90 days return to current the next month (2.5).
- The 2018–2019 default rates are read with the forbearance table (2.7); their comparison with the development sample is made with PSI in Phase 4.
- The median LGD on credit events is about four times higher in the crisis vintages (55.58% against 11.65% and 13.84%, 2.8–2.9); which defaults LGD is estimated on is settled at step 3.4 before expected loss is computed.

---

# Questions for Phase 3

- Step 3.2: fix a minimum number of defaults per weight-of-evidence bin before any binning.
- Step 3.2: whether weight-of-evidence binning on the development sample merges LTV and CLTV 61–70 with 71–80 if the same flatness appears there.
- Step 3.2: no 2018–2019 loan has a DTI above 50; check the dataset documentation before DTI is scored and monitored against those vintages.
- Step 3.2: whether loans with no observed window month (28 to 353 per vintage, `p2_no_window_loans.csv`) are left out of the development and out-of-time samples. They are in every Phase 2 rate as not defaulted, under the Default rule and A-003; their window outcome is assumed, not observed.
- Step 3.4: set the loss-severity cap rule on principle, before Phase 4 computes expected loss. Phase 2 reports loss severity uncapped.
- Step 3.4: which defaults LGD is estimated on. The 2016–2017 vintages have 82 credit-event resolutions and 284 paid-off defaults, and 198 unresolved defaults; the crisis vintages have far more credit events at much higher severity. The choice sets what the expected loss by risk band assumes about severity.

---

# Limitations

- Vintage default rates include Relief Refinance and pandemic-window loans, so they are not the development or out-of-time default rates.
- Band tables pool three crisis vintages and two post-crisis vintages; the per-vintage tables are in `p2_default_by_band_vintage.csv`.
- Rates are compared descriptively; no difference here is tested.
- LGD is measured on resolved defaults only; 43% of 2019 defaults and 19% of 2006 defaults are unresolved, so the measured LGD describes the resolved ones (A-005). Actual Loss excludes modification costs (Analysis Rules → LGD).
- The 90 and 120+ rows of the roll-rate matrices rest on fewer than 1,400 loan-months in the modelling and post-crisis eras (483 for the post-crisis 90 row), so those cells are less precise than the crisis ones.
- The 2018–2019 windows cross Freddie Mac's change of accounting cycle in May 2019 (user guide), which may shift transitions around that month.
- No crisis-era month carries a forbearance or disaster flag: the flags exist only from January 2014 (dataset documentation), so the forbearance rule leaves nothing out for those vintages.
- 28 to 353 loans per vintage have no month inside their window and count as not defaulted and not late: 27 to 335 per vintage (2006–2017) are first reported 25 to 149 months after their First Payment Date, and 18 to 66 per vintage have records only before their First Payment Date (`p2_no_window_loans.csv`; every loan has performance records, `key_checks.csv`).

---

# Related Documentation

- [PROJECT_INFO.md](../PROJECT_INFO.md): business question, metrics, analysis or decision rules
- [phase_01_data_preparation.md](phase_01_data_preparation.md): data quality and cleaning decisions
- [assumption_register.md](assumption_register.md)
- [charts.md](charts.md)

---

# Methods Explained

### Band tables by era, without 2016–2017

- **Decision:** default rates by band are computed for the crisis vintages (2006–2008) and the post-crisis descriptive vintages (2018–2019), each pooled; 2016 and 2017 appear at vintage level only. Per-vintage band tables are saved for reference.
- **Alternatives considered:** band tables for every vintage, including 2016–2017, would show default rates by predictor on the development and out-of-time samples before the scorecard bins are built; one table per vintage would put more segments under the minimum size.
- **How to read the result:** the band tables describe how risk ordered in two other periods; they do not set the scorecard bins.

### 95% Wilson interval

- **Decision:** every default rate is reported with its defaults, loans and a 95% Wilson score interval ($z = 1.96$); segments under the minimum size are flagged (Analysis Rules → Minimum segment size).
- **Alternatives considered:** the normal-approximation (Wald) interval has zero width when a segment has no defaults, so 0 of 300 would read as certain; the exact Clopper–Pearson interval is wider than needed at these sample sizes.
- **How to read the result:** the interval shows how precisely a rate is measured. Where two bands' intervals overlap, the table is not read as showing a difference between them; this is not a significance test.

### Roll-rate buckets and periods

- **Decision:** buckets Current, 30, 60, 90 and 120+, with exits Paid off (code 01), Credit event (codes 02, 03, 09, 15 or status RA) and Other exit; transitions between consecutive calendar months inside the outcome window (months 1–24), one matrix per era; transitions where either month is a forbearance or disaster month left out and counted.
- **Alternatives considered:** stopping at 90+ would hide what happens after the default point; following loans to the end of the data would mix ages and include the pandemic for the crisis loans; keeping forbearance months would show roll-forwards that the default rule does not count.
- **How to read the result:** each row shows where loans in that bucket are one month later; a high 90 to 120+ share with little cure supports 90+ days as the default point.

### Loss severity reported uncapped

- **Decision:** LGD is reported as recorded, with its spread, medians and the counts below 0 and above 1; the cap rule is set at step 3.4, on principle, before Phase 4 computes expected loss.
- **Alternatives considered:** capping at 0 and 1 in Phase 2 would set a modelling rule while reading the loss results, and would hide how many cases it affects.
- **How to read the result:** the Phase 2 LGD figures describe recorded losses; the expected loss in Phase 4 uses the capped or uncapped values that step 3.4 sets.

### Expected-order check

- **Decision:** each pair of neighbouring bands is compared with the direction fixed in Analysis Rules → Descriptive bands, leaving out "Not available", and each pair records whether either band is flagged and whether the intervals overlap.
- **Alternatives considered:** a single rank correlation across bands would not show which pair breaks the order; merging bands that break it would change a rule set before the data was read.
- **How to read the result:** a pair out of order with overlapping intervals is not evidence against the expected order; a pair out of order with separate intervals would need an explanation from the data.

---

# AI Assistance

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| `sql/02_business_analysis.sql`, `03_business_analysis.ipynb` | Claude drafted the queries and notebook cells | Interval macros checked against known values (0 of 300 gives an upper bound of 1.26%); notebook run from a fresh kernel; loans per vintage reconciled to Phase 1 |
| Findings, questions, limitations and Methods Explained | Claude drafted the text from the saved outputs | Each figure checked against the saved outputs by hand at Phase 2 close; `check_figures.py` run on the phase documents in Phase 5 (12 December 2026) |

---

# Exit Checklist

Proceed only when:

- [x] Primary business questions answered descriptively, each finding supported by an output: questions 1–4 in Findings 1–6, each with its `p2_` source
- [x] Every metric used is defined in PROJECT_INFO.md with its unit of analysis, denominator and time window: 24-month default rate, cumulative vintage default rate, roll rates, late-payment rate, LGD, EAD
- [x] Plausibility checks passed: row counts after every filter, joins checked against what drives them, additive totals reconcile, distinct counts not summed across groups, extreme values investigated: twelve checks asserted in the last cell of `03_business_analysis.ipynb`; the step 2.6 join that dropped loans with no window month was caught by its check and fixed; LGD above 1 described in Findings 6
- [x] Each metric's name matches its definition (rate or share, lost or at risk): the late-payment rate is named and labelled as not a default rate; LGD is a share of EAD lost on resolved defaults
- [x] No segment defined using the outcome is described as predicting it: every band is an origination field; no segment is built from outcomes
- [x] Questions for Phase 3 identified, and any need for advanced methods justified: Questions for Phase 3 (steps 3.2 and 3.4)
- [x] Methods Explained filled in for every method, rule or definition used in this phase
- [x] README updated: Progress, Reproducibility steps and Documentation table
- [x] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [x] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [x] `python3 tools/check_phase.py 2` passes (includes every notebook run from a fresh kernel): every line PASS, 11 December 2026

## Credit Risk module

- [x] Report every default rate with its numerator and denominator, and flag segments too small to trust: every rate table carries defaults, loans, a 95% Wilson interval and `flagged_small`, including the "Not available" bands
- [x] Keep late-payment measures separate from the default target. A share of borrowers with a 90+ day late payment on record is not a default rate unless default is defined that way: Findings 4, ever 60+ days under its own name
- [x] Check that rates move in the expected order across ordered bands (age, income, utilisation) and explain any band that does not: `p2_expected_order.csv`; the post-crisis LTV and CLTV 61–70 to 71–80 pair is explained in Findings 2

---

# Phase Outcome

The 24-month default rate is 1.81% to 4.47% for the 2006–2008 vintages and 0.50% to 0.63% for 2016–2019, and it generally follows the expected order across credit score, LTV, CLTV and DTI in both eras; the post-crisis LTV and CLTV comparisons between the 61–70 and 71–80 bands are the exceptions, with overlapping intervals. Roll rates support 90+ days as the default point. With the forbearance rule, the 2018–2019 rates are within 0.1 percentage points of the 2016–2017 ones; without it, they would be 2.52% and 4.55%. Losses on resolved defaults are far higher in the crisis vintages, and resolutions with LGD above 1 have, at the median, smaller balances and larger costs and unpaid interest relative to EAD than other credit-event resolutions. Phase 3 settles the minimum defaults per weight-of-evidence bin, the samples' treatment of loans with no observed window month, the LGD estimation sample and the cap rule.
