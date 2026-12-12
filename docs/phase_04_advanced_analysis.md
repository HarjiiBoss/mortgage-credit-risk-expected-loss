# Phase 4 — Advanced Analytics & Modelling

Phase 4 builds the application score on training loans with the methods fixed in [phase_03_method_selection.md](phase_03_method_selection.md), tests it on a random hold-out and the 2017 Q3–Q4 out-of-time sample, and turns its PD into expected loss by risk band and three cut-off options for the credit policy committee. The rules are in [PROJECT_INFO.md](../PROJECT_INFO.md). Every result describes 2016–2017 loans; none is a causal effect.

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Complete |
| Started | 2026-12-12 |
| Completed | 2026-12-12 |
| Owner | Taofeek Salami |
| Branch | `phase-4-advanced-analysis` |

---

# Work Done

| Section | Analysis | Method |
|---------|----------|--------|
| Modelling Population (`04_scorecard.ipynb`; `sql/03_modelling.sql` step 1) | Development and out-of-time loans with an observed window month; 440 development and 20 out-of-time loans left out under revision 1.3 (`p4_population_counts.csv`) | Sample sizes reconciled with Phase 1 (`sample_counts.csv`) before the exclusion |
| Random Hold-Out (`04_scorecard.ipynb`) | 70,677 development loans split into training (49,473 loans, 261 defaults) and hold-out (21,204 loans, 112 defaults); out-of-time 24,289 loans, 134 defaults (`p4_part_counts.csv`) | 30% stratified on the default flag, seed 20261212, loans sorted by `loan_id` first; checked: every loan in one part, 70/30 split, training and hold-out default rates equal (0.528%) |
| Binning and Weight of Evidence (`04_scorecard.ipynb`) | The 14 candidate fields binned on training loans only; WoE and information value per field (`p4_bins.csv`, `p4_information_value.csv`) | Phase 3 binning rules: 20 equal-size fine classes merged to at least 30 defaults and 5% of training loans and to one direction (Phase 0 direction for credit score, LTV, CLTV and DTI); coded fields merged by default rate. Checked: every loan in one bin per field, counts add to 49,473 loans and 261 defaults, every bin at the minimum, numeric bins monotonic |
| Variable Selection, Model and Points (`04_scorecard.ipynb`) | Seven fields selected; logistic regression on their WoE values; points per bin (`p4_selection.csv`, `p4_model.csv`, `p4_points.csv`) | Phase 3 selection rule, in order; unweighted, unpenalised `statsmodels` Logit; points at 600 for 50:1 odds and 20 to double the odds. Checked: mean predicted PD equals the training default rate; one loan's points added by hand equal the score from the model (644.7815); every rounded training score within half a point per field |
| Validation on the Hold-Out and Out-of-Time Samples (`04_scorecard.ipynb`) | The fixed scorecard scored on the hold-out and out-of-time samples, read here for the first time: discrimination, calibration by risk band, recall and precision at the cut-off options, and PSI (`p4_discrimination.csv`, `p4_calibration.csv`, `p4_calibration_summary.csv`, `p4_confusion.csv`, `p4_psi.csv`) | Phase 3 validation plan: risk bands fixed on training scores; stratified bootstrap with 2,000 resamples, seed 20261212; Wilson intervals; PSI against 0.10 and 0.25. Checked: every hold-out and out-of-time loan covered by the training bins |
| LGD, EAD Factor and Expected Loss by Risk Band (`04_scorecard.ipynb`) | LGD and EAD factor from training defaults with bootstrap intervals; LGD described by risk band; expected loss by risk band on each sample; strategy table of the three cut-off options (`p4_lgd_ead.csv`, `p4_lgd_by_band.csv`, `p4_expected_loss_by_band.csv`, `p4_strategy_table.csv`) | Phase 3 settings: LGD floored at 0, exposure-weighted, paid-off defaults at 0; EAD factor of original balance; 2,000 bootstrap resamples, seed 20261212. Checked: training defaults match the model's count; shares in each option add to 100%; expected loss over the bands equals the portfolio figure |
| Sensitivity Checks (`04_scorecard.ipynb`; `sql/03_modelling.sql` step 2) | The four checks fixed before the samples were drawn, each with the score unchanged (`p4_sensitivity.csv`, `p4_downturn_el.csv`) | Alternative outcomes rebuilt from each out-of-time loan's window months; same bootstrap and seed. Checked: the Default rule rebuilt in the same query matches the tested outcome for every loan |

---

# Decision

The application score meets the primary comparison set in Phase 3: on the out-of-time sample its AUC is 0.809 (95% interval 0.774–0.841), above the 0.70 threshold, and it meets the calibration criterion. Its predicted PD can therefore be used for expected loss by risk band and the cut-off options, for loans like those originated in 2016–2017.

---

# Results

<!-- One subsection per question, primary first. Effect sizes with confidence intervals before p-values; practical significance against the threshold set in advance; corrected and exploratory comparisons kept apart. -->

## 5. How well does the score rank and predict default? (primary)

| Sample | Loans | Defaults | AUC (95% interval) | Gini | KS (95% interval) |
|--------|------:|---------:|-------------------:|-----:|------------------:|
| Training | 49,473 | 261 | 0.822 (0.798–0.845) | 0.644 | 0.511 (0.470–0.569) |
| Hold-out | 21,204 | 112 | 0.810 (0.773–0.845) | 0.619 | 0.488 (0.432–0.576) |
| Out-of-time | 24,289 | 134 | 0.809 (0.775–0.841) | 0.617 | 0.466 (0.422–0.546) |

- The out-of-time AUC of 0.809 is above the 0.70 threshold, and the whole 95% interval is above it. It is 0.001 below the hold-out AUC, under the 0.05 flag.
- Calibration: on the out-of-time sample the mean predicted PD is 0.605% against an observed 0.552% (95% Wilson interval 0.466–0.653%), and all 10 risk bands have their mean predicted PD inside their interval. On the hold-out, 0.533% against 0.528% (0.439–0.635%), with 9 of 10 bands inside (band 7: predicted 0.117%, observed 0.280%, interval 0.128–0.610%). Both meet the criterion. On the out-of-time sample the predicted PD is above the observed rate overall and in the riskiest band (2.563% against 2.180%), inside the intervals.
- Recall and precision at the cut-off options (out-of-time): declining the riskiest band (2,936 loans, 12.1%) flags 64 of 134 defaults (recall 47.8%, precision 2.18%); declining two bands flags 92 (68.7%); three bands, 105 (78.4%). Adding the referred band raises recall to 68.7%, 78.4% and 88.8%. Hold-out recall is 1.6 to 5.3 points lower for the same options (`p4_confusion.csv`).

Sources: `p4_discrimination.csv`, `p4_calibration.csv`, `p4_calibration_summary.csv`, `p4_confusion.csv`.

## 6. What expected loss does each risk band carry, and what would each cut-off option give?

**Components (training defaults).** Exposure-weighted LGD is 2.53% (95% interval 1.29–4.06%), from 172 resolved defaults: 140 paid off at no loss and 32 credit events. A further 89 of the 261 training defaults are unresolved and left out (A-005). The EAD factor is 0.978 (0.976–0.980): defaulted loans still owed 97.8% of their original balance. Source: `p4_lgd_ead.csv`.

**LGD by risk band.** Bands 1 and 2 hold 76 and 35 resolved defaults, with LGD of 2.29% and 3.34%; bands 3 to 9 each hold fewer than 30 and are flagged, and band 10 has none. The data does not show severity differing between the two bands that can be read, and cannot show it for the rest (`p4_lgd_by_band.csv`).

**Expected loss by risk band (out-of-time).** The riskiest band carries an expected loss rate of 0.061% of original balance ($0.35m on $577m), and the safest 0.001%; the whole sample, 0.014%. These rates are small because the base-case LGD is small: 140 of the 172 resolved training defaults paid off at no loss. Training and hold-out rates by band are within 0.002 percentage points of these (`p4_expected_loss_by_band.csv`).

**Strategy table (out-of-time).**

| Option | Declined | Referred | Accepted | Accepted default rate (95% interval) | Share of expected loss declined or referred |
|--------|---------:|---------:|---------:|-------------------------------------:|-------------------------------------------:|
| Decline band 1, refer band 2 | 12.1% | 11.2% | 76.7% | 0.225% (0.167–0.305%) | 67.3% |
| Decline bands 1–2, refer band 3 | 23.3% | 10.6% | 66.1% | 0.181% (0.126–0.259%) | 79.9% |
| Decline bands 1–3, refer band 4 | 33.9% | 11.1% | 55.1% | 0.112% (0.068–0.185%) | 87.8% |

The out-of-time default rate across all loans is 0.552%. Each option lowers the accepted default rate and moves more expected loss out of the accepted book, at the cost of declining and referring more loans; the hold-out gives the same pattern (`p4_strategy_table.csv`). Choosing among them is the credit policy committee's decision (Phase 3).

## 7. How far do other populations differ from the development sample?

| Comparison | PSI, application score | Fields above 0.10 |
|------------|-----------------------:|-------------------|
| Hold-out | 0.0004 | None |
| Out-of-time | 0.0150 | None (highest: loan purpose 0.058) |
| 2018–2019 vintages | 0.0147 | None (highest: loan purpose 0.058) |
| Crisis vintages | 0.0522 | Credit score 0.132, original loan amount 0.151 (moderate shift) |

- Every score PSI is below 0.10, so the out-of-time results come from a stable population.
- The crisis vintages' score distribution is stable at 0.052 even though two of its fields show a moderate shift; crisis and post-crisis PSI describes population shift and is not a test of the score (Phase 3). 76 crisis loans and 1 loan from 2018–2019 have a value the training bins do not cover and are left out of PSI.

Source: `p4_psi.csv`.

## Model (predictive models only)

**Fields.** Of the 14 candidates, five fell below the IV floor of 0.02 (channel 0.019, property type, term, units and occupancy; the last three collapsed to one bin under the bin minimum). CLTV (IV 0.140) and mortgage insurance (0.095) were dropped for WoE correlation of 0.933 and 0.727 with LTV (0.160). Credit score (IV 1.075) passed the leakage check: the user guide defines it as the score used to evaluate the borrower during origination. No field had a wrong-signed coefficient, and the cap of 13 was not reached. Source: `p4_selection.csv`.

| Field | Bins | IV | Coefficient | Std. error | p-value |
|-------|-----:|---:|------------:|-----------:|--------:|
| Credit score | 4 | 1.075 | −1.022 | 0.071 | <0.001 |
| Number of borrowers | 2 | 0.223 | −1.032 | 0.145 | <0.001 |
| DTI | 4 | 0.177 | −0.692 | 0.177 | <0.001 |
| LTV | 4 | 0.160 | −0.804 | 0.174 | <0.001 |
| First-time homebuyer | 2 | 0.098 | −0.237 | 0.216 | 0.274 |
| Loan purpose | 3 | 0.066 | −0.248 | 0.295 | 0.400 |
| Original loan amount | 4 | 0.038 | −0.477 | 0.329 | 0.146 |

Every coefficient is negative, as WoE coding requires. Three fields have p-values above 0.05; the Phase 3 rule does not select by p-value, so they stay, and the hold-out shows whether they help. Source: `p4_model.csv`.

**Points.** Credit score spans the widest range, from 43 points (665 or below) to 134 (above 750); training scores run from 548 to 739, median 667. The full table is in `p4_points.csv`.

**Bins worth noting.** Missing credit scores join the band above 750, and missing DTI the band at 28 or below, because those bins are closest to them in training default rate (Phase 3 rule). Occupancy and term each collapsed to one bin: investor and second-home loans are each under 5% of training loans, and almost every loan has a 360-month term.

Hold-out and out-of-time performance are under question 5 above.

---

# Robustness and Sensitivity

Out-of-time sample, score unchanged. Source: `p4_sensitivity.csv`, `p4_downturn_el.csv`.

| Analysis | Result | Same decision? |
|----------|--------|----------------|
| Main result (Default rule as set) | 134 defaults; AUC 0.809 (0.772–0.841); calibrated, 10 of 10 bands | — |
| 1. Default at 180+ days | 55 defaults; AUC 0.833 (0.793–0.873); not calibrated: mean predicted PD 0.606% against an observed 0.226%, 6 of 10 bands inside | No: the score ranks 180+ defaults at least as well, but its PD is set for 90+ and overstates a 180+ rate, so it would need recalibrating before use under that definition |
| 2. Forbearance months counted | 158 defaults; AUC 0.792 (0.759–0.824); calibrated, 9 of 10 bands | Yes |
| 3. Early payoffs left out | 3,463 loans left out, 20,826 kept, 134 defaults; AUC 0.811 (0.777–0.843); calibrated, 10 of 10 bands | Yes |
| 4. Downturn LGD | Crisis-vintage LGD 37.50% (3,735 resolved defaults, 2,627 credit events) against 2.53%: expected loss rises 14.8 times, from 0.0135% to 0.200% of original balance (riskiest band 0.061% to 0.908%) | Yes for the ranking of bands and each option's share of expected loss, which one LGD for every band leaves unchanged; the level of expected loss is not robust to loss severity |

The main row's AUC interval differs from the primary result (0.775–0.841) in the third decimal because its bootstrap resamples are drawn separately; the primary result is the one in question 5.

---

# Limitations

## Validity

<!-- Assumptions the results depend on that the data cannot confirm, each with its register ID. -->

- The base-case LGD rests on 172 resolved training defaults; 89 more are unresolved (A-005). If unresolved defaults lose more than resolved ones, LGD and expected loss are understated. The downturn sensitivity (crisis-vintage LGD) shows how far expected loss would move.
- The PD is calibrated to the 90+ definition: under 180+ days it overstates the default rate (0.606% predicted against 0.226% observed), so it is not a 180+ PD.
- Missing credit score and DTI values are scored with the lowest-risk bins, because the binning rule joins a small missing group to the bin closest in training default rate; each missing group was under the bin minimum in training, so its own default rate is not measured precisely enough to confirm that placement.
- The out-of-time sample is 2017 Q3–Q4 loans, observed before March 2020; performance on loans made in other conditions is shown only through PSI, not tested.

## What the Results Do Not Show

- That any field causes default: the coefficients and bins describe how default was associated with origination fields in 2016–2017 loans.
- What a cut-off would do to future losses or volumes: the data holds only loans Freddie Mac acquired, so declined applications and the result of manual review are not observed.
- The profit of any option: funding, operating and margin figures are not in the data (Scope).
- That expected loss would stay this low in a downturn: with crisis-vintage loss severity it is about 15 times higher (sensitivity 4).

---

# Methods Explained

<!-- The reasoning behind this phase's choices, written for a reviewer such as a hiring manager or a client's analyst (Playbook Part V → Reasoning in the Project Files). One block per method, rule or definition; state each point once, plainly. This is a decision record, not a tutorial: background on how a method works belongs in analyst-knowledge-base. Delete the example block if the phase used none. -->

### Order of merging when binning

- **Decision:** within the Phase 3 rules, a neighbouring pair that breaks the direction is merged first; then the smallest bin under the minimum joins the neighbour closer to it in default rate; repeated until every bin passes. For loan amount and term, the direction is the sign of the rank correlation between fine-class order and fine-class default rate on training loans. Wrong-signed fields would have been removed lowest IV first (none occurred).
- **Alternatives considered:** merging small bins before fixing direction can leave a merged bin out of order and need a second pass; choosing directions by eye would not be repeatable.
- **How to read the result:** the same training data always gives the same bins, and every numeric field's points move one way.

### Values the training bins do not cover

- **Decision:** a hold-out or out-of-time loan with a value no training bin covers stops the notebook; in the crisis and 2018–2019 populations such loans (76 and 1) are counted and left out of PSI.
- **Alternatives considered:** placing them in the nearest bin would assign a score the training data gives no basis for.
- **How to read the result:** every validated loan is scored by the rules it was built on; PSI for the descriptive populations covers all but a handful of loans.

### Sensitivity checks with the score held fixed

- **Decision:** each check changes one assumption and re-tests the unchanged score, after confirming that the Default rule rebuilt in the same query matches the outcome the score was tested on.
- **Alternatives considered:** refitting the score under each alternative would test the method's ability to refit, not whether the conclusion depends on the assumption.
- **How to read the result:** a change in the verdict is due to the changed assumption alone. The 180+ result shows a calibration limit, not a ranking one.

---

# AI Assistance

<!-- Principle 9: record which parts of this phase an AI tool drafted or wrote, and how each was checked against the files or outputs. One row per part; write "None" if no AI tool was used. -->

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| `sql/03_modelling.sql` and `notebooks/04_scorecard.ipynb` | Claude wrote the SQL, the binning, selection, validation, expected loss and sensitivity code | Each section tested on synthetic data first; run by the author from a fresh kernel; built-in checks (counts against Phase 1, bins at the minimum and monotonic, the hand check of the points, the rebuilt Default rule); two errors found by running (a name reused, rounding too coarse) were fixed and rerun |
| Results, limitations and Methods Explained | Claude drafted the text from the saved outputs | Each figure checked against the outputs; `check_figures.py` at phase close |

---

# Exit Checklist

Proceed only when:

- [x] Methods run as selected in Phase 3, with inputs reconciled to Phase 2: sample sizes reconciled to Phase 1 (`sample_counts.csv`); every setting from the Phase 3 document
- [x] Library results checked by a manual calculation or a second method: one loan's points added by hand equal the model's score; mean predicted PD equals the training default rate
- [x] Effect sizes reported with confidence intervals, not p-values alone
- [x] Practical significance stated against the threshold set in advance: out-of-time AUC against 0.70 and the calibration criterion
- [x] Multiple comparisons handled: primary comparison fixed in advance, others marked exploratory or corrected: others reported with intervals, no significance tests (Phase 3)
- [x] No split or filter on a variable measured after assignment (experiments): not an experiment; samples split by origination date and at random
- [x] Predictive inputs were known before the outcome; performance measured on held-out data (predictive models)
- [x] Random seeds set for every random step: 20261212 for the split and every bootstrap
- [x] Robustness and sensitivity checks reported whatever their result, including the 180+ check that changes the verdict
- [x] Assumption register updated; validity limits and what the results do not show documented
- [x] Findings supported by evidence, with business implications explained and ready for stakeholder communication
- [x] Methods Explained filled in for every method, rule or definition used in this phase (settings fixed in Phase 3 are explained there)
- [x] README updated: Status line, Progress, Reproducibility steps and Documentation table
- [x] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [x] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [x] `python3 tools/check_phase.py 4` passes (includes every notebook run from a fresh kernel): every line PASS, 12 December 2026

## Credit Risk module

- [x] Split the data before designing bins, cut-offs, tiers or overrides, and design them on the training part only. Rules set on all the data make the test-set result optimistic: hold-out drawn in step 4.2, before any binning; bins, risk bands, LGD and EAD factor from training only
- [x] When the data has dates, validate on a later period (out-of-time) as well as a random hold-out.
- [x] Report AUC and Gini with the confusion matrix, recall and precision at the threshold used, and check calibration before calling any score a probability of default. Class weighting changes the scores' scale: unweighted model; `p4_confusion.csv`; calibration passed on hold-out and out-of-time
- [x] Compute expected loss (PD × LGD × EAD) only from real balances and losses. Measure LGD only on defaults that have been resolved.
- [x] A tier or profile built by looking at who defaulted describes past default; it is not a prediction (Principle 4 → Predictive Claims): risk bands are cut from training scores; predictions are claimed only from hold-out and out-of-time results

---

# Phase Outcome

The application score meets the primary comparison: out-of-time AUC 0.809 (0.775–0.841) against a threshold of 0.70, and calibrated, with PSI stable. The verdict holds when forbearance months count and when early payoffs are left out; under a 180+ definition the score still ranks well but its PD would need recalibrating. Expected loss by risk band rests on a base-case LGD of 2.53% and rises about 15 times at crisis loss severity, so Phase 5 reports the three cut-off options with both levels.
