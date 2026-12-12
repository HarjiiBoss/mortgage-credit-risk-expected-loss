# Phase 3 — Analytical Method Selection

Phase 2 described what happened; questions 5 to 7 (PROJECT_INFO.md → Supporting Analytical Questions) ask what a score built at origination would predict, what expected loss each risk band carries, and how far later populations differ from the one the score is built on. Answering them needs a model tested on loans it was not built on, so this document fixes the scorecard, validation, expected loss and cut-off methods before any binning or fitting. The descriptive results that raised the questions are in [phase_02_business_analysis.md](phase_02_business_analysis.md).

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Complete |
| Started | 2026-12-12 |
| Completed | 2026-12-12 |
| Owner | Taofeek Salami |
| Branch | `phase-3-method-selection` |

---

# Timing of These Choices

Every choice here is made after Phase 2. Phase 2 showed default rates by band for the crisis (2006–2008) and post-crisis (2018–2019) vintages only; no default rate by predictor has been computed on the development or out-of-time samples (2016–2017). The rules fixed in Phase 0 (PROJECT_INFO.md → Analysis Rules) are not changed here unless a revision is recorded.

| Date | Choice | Phase 2 results it could draw on |
|------|--------|----------------------------------|
| 2026-12-12 | Minimum per weight-of-evidence bin: 30 defaults and 5% of training loans | None by predictor for 2016–2017; the number matches the Phase 0 minimum segment size |
| 2026-12-12 | Loans with no window month left out of the development and out-of-time samples (PROJECT_INFO.md revision 1.3) | Their count by vintage (`p2_no_window_loans.csv`); they have no observed window outcome |
| 2026-12-12 | Binning: 20 equal-size fine classes, merged to the bin minimum and to the Phase 0 direction for credit score, LTV, CLTV and DTI | The post-crisis LTV and CLTV 61–70 to 71–80 pair (Phase 2); the rule applies the direction set in Phase 0 rather than a choice for that pair |
| 2026-12-12 | Candidate fields: 14 origination fields; interest rate, geography, seller, special program and super-conforming flag left out | Phase 2 default rates by band for the crisis and post-crisis vintages; each exclusion rests on circularity, fair lending or duplication, not on a default rate |
| 2026-12-12 | Variable selection: IV of at least 0.02, a leakage check above 0.5, correlation limit 0.7 on WoE values, wrong-sign fields removed one at a time; no stepwise search | The LTV and CLTV correlation of 0.986 from the Phase 1 development-sample profile (no outcome); no information value has been computed |
| 2026-12-12 | Logistic regression: unweighted and unpenalised, by maximum likelihood (`statsmodels` Logit), no resampling | The overall default rates by vintage (about 0.5% in 2016–2017); no model has been fitted |
| 2026-12-12 | Points: 600 at odds of 50:1, 20 points to double the odds, whole points per bin | None; a linear rescaling does not change any ranking or validation measure |
| 2026-12-12 | Random hold-out: 30% of the development sample, stratified on the default flag, seed 20261212 | The development sample's size and approximate default count; no outcome by predictor |
| 2026-12-12 | Calibration criterion: overall mean predicted PD inside the observed rate's 95% Wilson interval, and inside the interval in at least 8 of 10 score deciles, on each of the hold-out and the out-of-time sample | None; no score exists |
| 2026-12-12 | PSI: score deciles and each selected field's bins, training against hold-out, out-of-time, crisis and 2018–2019; read against 0.10 and 0.25 | Phase 2 descriptive differences between eras; no score or bins exist |
| 2026-12-12 | Intervals: stratified bootstrap, 2,000 resamples, seed 20261212, percentile 95% intervals for AUC, Gini and KS; Wilson intervals for rates | None; no score exists |
| 2026-12-12 | Primary comparison: the application score on the out-of-time sample, usable when AUC is at least 0.70 and the calibration criterion is met | None; no score exists |
| 2026-12-12 | LGD floored at 0, not capped above 1 | Phase 2 uncapped LGD: 263 crisis and 5 later credit-event resolutions above 1, 2 to 25 per vintage below 0; the rule follows the LGD definition and the Basel floor, not those counts |
| 2026-12-12 | LGD estimation sample: resolved defaults in the training part of the development sample; crisis-vintage LGD as a downturn sensitivity | Phase 2 counts and median LGD by vintage; the choice follows period matching and the split rule |
| 2026-12-12 | One exposure-weighted LGD for every risk band; no segments, no model | The Phase 2 count of 2016–2017 credit-event resolutions (82), against the 30-default minimum segment size |
| 2026-12-12 | EAD at origination: factor of total EAD ÷ total original balance over training defaults, applied to each loan's original balance | None; no EAD has been summarised for 2016–2017 |
| 2026-12-12 | Cut-off basis: 10 risk bands (training score deciles); options declining the riskiest 1, 2 or 3 bands and referring the next; no single cut-off recommended | None; no score exists. The basis follows the Scope (no margin data) and the Objectives (options for the credit policy committee) |
| 2026-12-12 | Sensitivity checks (added at the start of Phase 4, before any sample was drawn): default at 180+ days, forbearance months counted, early payoffs left out, downturn LGD | Phase 2 results, including the forbearance rule's effect (78 and 75 loans in 2016 and 2017); no sample, score or model existed. Omitted from the Phase 3 close and recorded here before any Phase 4 work |
| 2026-12-12 | Model size: at most 13 fields, from 261 training defaults at 20 per field (added in Phase 4 after the samples were drawn, before any binning) | The training default count (`p4_part_counts.csv`); no bin, information value or model existed |

---

# Selected Methods

| Question | Method | Role |
|----------|--------|------|
| 5. How well does a score built on origination fields rank and predict default? | Scorecard: weight-of-evidence binning on training loans, logistic regression on the binned variables, points scaling (settings below) | Primary |
| 6. What expected loss rate does each risk band carry? | Expected loss by risk band: PD from the calibrated score × LGD × EAD (settings below) | Primary |
| 6. What decline, refer and accept shares and accepted default rate would each cut-off option give? | Strategy table on the risk bands: three cut-off options (settings below) | Secondary |
| 7. How far do the out-of-time, 2018–2019 and crisis populations differ from the development sample? | Population stability index of the score and of each selected field (Validation Plan) | Guardrail |

**LGD and expected loss settings**

- Loss severity: each resolved default's LGD is $\max(\text{Actual Loss}/\text{EAD},\ 0)$: floored at 0, not capped above 1.
- Estimation sample: resolved defaults in the training part of the development sample, exposure-weighted, paid-off defaults at a loss of 0, with a bootstrap interval. Sensitivity in Phase 4: expected loss recomputed with the crisis vintages' LGD as a downturn view.
- EAD at origination: an EAD factor, total EAD ÷ total original balance over defaulted loans in the training part of the development sample, reported with a bootstrap interval; each loan's EAD is the factor × its original balance. Expected loss rate for a band: $\sum_{i} \text{PD}_i \times \text{LGD} \times \text{EAD}_i \,/\, \sum_{i} \text{Original balance}_i$ over the band's loans.
- One LGD for every risk band, with no segments and no model. Phase 4 also describes the resolved training defaults' LGD by risk band, flagged where a band is under the minimum segment size.

**Cut-off settings**

- Risk bands: 10 equal-size bands of the application score, fixed on training scores; the same bands are used for calibration and PSI.
- Cut-off options: decline the riskiest 1, 2 or 3 bands and refer the next band in each case. For each option, on training, hold-out and out-of-time: decline, refer and accept shares; default rate among accepted loans with its 95% Wilson interval; expected loss rate of accepted loans; share of total expected loss in the declined and referred bands. No single cut-off is recommended: the credit policy committee chooses.

**Scorecard settings**

- Every weight-of-evidence bin holds at least 30 defaults and at least 5% of training loans. Bins below either minimum are merged with a neighbouring bin before any weight of evidence is used.
- The development and out-of-time samples hold only loans with at least one performance month inside their window (revision 1.3); the loans left out are counted by sample when the samples are drawn in Phase 4.
- Candidate fields (14): credit score, LTV, CLTV, DTI, original loan amount, original term, mortgage insurance, number of units, number of borrowers, first-time homebuyer, occupancy, channel, property type and loan purpose. Left out: original interest rate (set by the lender partly from the risk the score measures, and mostly reflects the vintage), property state, metropolitan area and postal code (fair-lending risk; reported descriptively only), seller name (identifies the lender, not the borrower), special eligibility program (marks affordable-lending programs, the same fair-lending concern) and the super-conforming flag (largely repeats loan amount and high-cost locations).
- Numeric fields: 20 equal-size fine classes on training loans, then neighbouring classes merged until every bin meets the minimum and the weight of evidence moves in one direction. For credit score, LTV, CLTV and DTI the direction is the one fixed in Phase 0 (PROJECT_INFO.md → Analysis Rules → Descriptive bands); for any other numeric field it is the direction the training data shows.
- Coded fields: one bin per code; a code below the minimum is merged with the code closest to it in training default rate. A "Not available" category is its own bin if it meets the minimum, and is otherwise merged the same way.
- Variable selection, on training loans only: (1) keep fields with information value (IV) of at least 0.02; (2) a field above 0.5 is checked for leakage before it is used; (3) of any pair whose WoE values correlate above 0.7 in absolute value, keep the one with the higher IV; (4) after fitting, remove any field whose coefficient has the wrong sign, one at a time, refitting after each; (5) no stepwise selection; (6) at most 13 fields in the final model (261 training defaults at 20 per field): if more remain after (1) to (4), the field with the lowest IV is dropped until 13 remain. Rule (6) was added on 12 December 2026, after the samples were drawn and before any binning.
- Model: logistic regression on the WoE values of the selected fields, fitted by maximum likelihood with no class weights, no penalty and no resampling (`statsmodels` Logit), so predicted values stay on the default-rate scale and calibration can be checked directly.
- Points (the application score): $\text{Score} = \text{Offset} + \text{Factor} \times \ln(\text{odds})$, with odds of non-default to default, 600 points at odds of 50:1 and 20 points to double the odds, so $\text{Factor} = 20/\ln 2$ and $\text{Offset} = 600 - \text{Factor} \times \ln 50$. Each bin's points are $\text{Factor} \times (\beta\,\text{WoE} + \alpha/n) + \text{Offset}/n$ for $n$ fields, rounded to whole points; the sign convention is checked once by hand against the library result in Phase 4. The name "application score" keeps it apart from the borrower's credit score, which is one of its inputs.
- DTI: every 2016–2019 vintage, development sample included, records DTI from 1 to 50 (`outputs/profile_numeric.csv`, `outputs/dev_profile_numeric.csv`); the July 2026 user guide documents 0–65% and gives no reason for the 50 ceiling. DTI is binned as recorded; its top bin is open-ended, so crisis-vintage loans above 50 fall in it when population stability is measured.

---

# Assumptions of the Methods

| Assumption | Why it matters | Status |
|------------|----------------|--------|
| Loss severity is the same in every risk band | Expected loss differs across bands only through PD and EAD; if riskier bands also lose more when they default, their expected loss is understated | Untested; Phase 4 describes LGD by risk band on resolved training defaults |
| Resolved defaults represent the losses of unresolved ones (A-005) | About a third of 2016–2017 defaults are unresolved; if they lose more, LGD and expected loss are understated | Untested; carried from the assumption register |

---

# Validation Plan for Phase 4

<!-- Fix the first three lines before Phase 4 starts. -->

**Primary comparison:** the application score on the out-of-time sample (2017 Q3–Q4). It is usable for the cut-off decision when its AUC is at least 0.70 (Gini 0.40), reported with its bootstrap interval, and it meets the calibration criterion. The result is reported whether it passes or fails.

**Other comparisons:** hold-out AUC, Gini, KS and calibration; out-of-time Gini and KS; PSI of the score and of each selected field; the fall in AUC from hold-out to out-of-time, flagged when above 0.05; crisis and 2018–2019 PSI (description only); expected loss by risk band and the cut-off options. Each is reported with its interval; no significance test is run, so no multiple-testing correction applies.

**Random seed:** 20261212 for every random step: the random hold-out (30% of the development sample, stratified on the default flag), drawn before any binning, and the bootstrap resamples for the intervals.

| Validation Activity | Purpose |
|---------------------|---------|
| Random hold-out: 30% of the development sample, stratified on the default flag, split off before any binning and untouched until the score is fixed | Tests whether the score generalises to loans like those it was built on; separates overfitting from a change over time |
| Calibration on the hold-out and the out-of-time sample: (1) overall mean predicted PD inside the 95% Wilson interval of the overall observed default rate; (2) mean predicted PD inside the decile's Wilson interval in at least 8 of 10 score deciles. Both must hold on a sample for the score to be called a PD on it; the result is reported either way | The calibration guardrail (PROJECT_INFO.md): expected loss needs the predicted level of risk to be right |
| Population stability index of the score (10 deciles fixed on training) and of each selected field (its scorecard bins), training against the hold-out, the out-of-time sample, the crisis vintages and the 2018–2019 vintages; below 0.10 stable, 0.10–0.25 moderate shift, above 0.25 significant shift; an empty bin's share is set to 0.0001 | The PSI guardrail (PROJECT_INFO.md): out-of-time results are read with their PSI, and above 0.25 are reported as coming from a shifted population; crisis and post-crisis PSI describes population shift and is not a test of the score |
| Intervals: AUC, Gini and KS on the hold-out and the out-of-time sample with percentile 95% intervals from a stratified bootstrap (defaults and non-defaults resampled separately, 2,000 resamples, seed 20261212); every rate with its 95% Wilson interval | A fall from hold-out to out-of-time is read against how precisely each is measured, not from point estimates alone |
| Sensitivity checks, with the fitted score unchanged, each reporting the primary comparison (out-of-time AUC and calibration): (1) default at 180+ days instead of 90+; (2) forbearance and disaster months counted toward the 90+ condition; (3) loans paid off within the window left out of the denominator instead of counted as not defaulted; (4) expected loss recomputed with the crisis vintages' LGD (downturn view). Added 12 December 2026 at the start of Phase 4, before any sample was drawn | Shows whether the conclusion depends on a Phase 0 rule a reviewer could question; a 36-month window is not used because for 2016–2017 loans it runs into March 2020 and later, outside comparable conditions |

<!-- Examples: reconcile the inputs with Phase 2 totals, check a library result by hand, hold-out or out-of-time evaluation, assumption checks, sensitivity checks fixed in advance. -->

---

# Methods Considered and Not Used

- **Gradient boosting or random forests for PD:** may rank slightly better, but give no points table a credit committee can read bin by bin, and their probabilities need separate calibration.
- **Survival models (time to default):** answer when a loan defaults; the decision here needs whether it defaults within 24 months, which logistic regression answers directly.
- **Roll-rate (Markov) projection of losses:** forecasts an existing book's losses month by month; the question is a decision at origination, before any payment history exists.
- **IFRS 9 staging and lifetime expected credit loss:** an accounting provision for loans already on the book; the expected loss here is a 24-month input to origination pricing.
- **Reject inference:** would estimate how declined applications would have performed, but the data holds only loans Freddie Mac acquired, with no declined applications to infer from.
- **Beta regression or a two-stage model for LGD:** needs far more than about 40 credit-event resolutions in training.
- **Hosmer–Lemeshow test, stepwise selection, class weighting and over-sampling (SMOTE), DeLong intervals:** considered and not used; reasons in Methods Explained.

---

# Limitations

- The data holds only loans Freddie Mac acquired: applications that were declined, or approved and not sold to Freddie Mac, are not in it, so the score is built and tested on accepted loans only.
- The score and expected loss describe what predicted default and loss in 2016–2017 loans; they are associations, not causes, and the score is not shown to work for loans made in different conditions beyond the out-of-time and PSI results.
- LGD rests on resolved defaults only; about a third of 2016–2017 defaults are unresolved (A-005), so the base-case LGD describes the resolved ones.
- The hold-out holds about 10 defaults per score decile, so each decile's interval is wide: the calibration check catches large errors in level or shape, not small ones.
- Leaving location out of the score does not by itself show the score is fair: fields such as loan amount can still differ by location. The data holds no protected characteristics of borrowers, so no fair-lending test of the score can be run.

---

# Methods Explained

### Cut-off options rather than a single cut-off

- **Decision:** a strategy table of three cut-off options on 10 training-score risk bands, each reported with its shares, accepted default rate, expected loss rate of accepted loans and share of expected loss removed.
- **Alternatives considered:** an expected-loss threshold for declining a band needs a margin the data does not hold, so its value would be invented; a target accepted default rate is equally arbitrary without the committee's risk appetite and leaves out loss severity.
- **How to read the result:** each option shows what the cut-off costs in lending declined or referred against the expected loss it removes. Choosing among them is the credit policy committee's decision; profit is out of scope.

### EAD factor at origination

- **Decision:** EAD at origination is an observed factor, total EAD over total original balance among training defaults, applied to each loan's original balance.
- **Alternatives considered:** EAD equal to the original balance ignores repayment before default, which the data records; an amortisation schedule needs an assumed default month and ignores modifications and curtailments that the observed ratio already reflects.
- **How to read the result:** the factor shows how much of the original balance was still owed when training loans defaulted; within a 24-month window it is expected to be close to 1.

### One LGD for every risk band

- **Decision:** a single exposure-weighted LGD from resolved training defaults is applied to every risk band.
- **Alternatives considered:** averages by LTV group (80 or below, above 80) would leave each group with about 20 credit-event resolutions, under the 30-default minimum; an LGD regression model cannot be supported by about 40 credit-event resolutions.
- **How to read the result:** the ranking of expected loss across bands comes from PD. Equal severity across bands is an assumption, checked descriptively in Phase 4.

### LGD estimation sample

- **Decision:** the base-case LGD is estimated on resolved defaults in the training part of the development sample; the crisis vintages' LGD is used only as a downturn sensitivity in Phase 4.
- **Alternatives considered:** pooling all vintages would let the 2,627 crisis credit-event resolutions set the base case, so a 2006–2008 severity would be multiplied by a 2016–2017 PD; crisis LGD as the base case suits a regulatory capital figure, but would overprice every risk band in an expected loss meant as a pricing input.
- **How to read the result:** PD and LGD come from the same loans and period, and LGD is designed on training data like the bins. The downturn sensitivity shows how far expected loss rises if losses on default return to crisis severity.

### LGD floor without a cap

- **Decision:** LGD is floored at 0 and not capped above 1.
- **Alternatives considered:** capping at 1 would cut the recorded loss on the 263 crisis resolutions above 1 (up to 240%) to their balance, understating expected loss where losses are highest; leaving negative values would let a sale that beat the balance reduce expected loss, crediting a gain from default.
- **How to read the result:** expected loss keeps the full recorded cost of foreclosure, including expenses and unpaid interest (Actual Loss as Freddie Mac computes it), and counts no recovery above the balance as a gain, as the Basel IRB floor does.

### Sensitivity checks

- **Decision:** four checks that keep the fitted score fixed and change one assumption each: default at 180+ days, forbearance months counted, early payoffs left out of the denominator, and downturn LGD. Fixed on 12 December 2026 at the start of Phase 4, before any sample was drawn; they were omitted when Phase 3 closed.
- **Alternatives considered:** the downturn LGD alone would leave the default definition untested; a 36-month window would mix pandemic months into the 2016–2017 outcomes, so a difference could not be read as a property of the score.
- **How to read the result:** if the out-of-time AUC and calibration hold under each check, the conclusion does not depend on that rule; a check that changes the verdict is reported beside the main result, which it does not replace.

### Primary comparison and discrimination threshold

- **Decision:** the decision rests on the application score's performance on the out-of-time sample: AUC of at least 0.70 and the calibration criterion met.
- **Alternatives considered:** requiring the AUC's lower 95% bound to reach 0.70 would, with roughly 150 out-of-time defaults (estimated), need a point estimate near 0.74, stricter than the usual floor for application scorecards; using the hold-out as the primary comparison would overstate performance on new business, because it shares its period with training.
- **How to read the result:** an AUC of 0.70 is the floor commonly treated as usable for application decisions. Meeting both conditions supports using the score and its PD for the cut-off; meeting only the AUC supports ranking but not expected loss from its PD.

### Intervals for the ranking measures

- **Decision:** a stratified bootstrap (defaults and non-defaults resampled separately) with 2,000 resamples and seed 20261212, giving percentile 95% intervals for AUC, Gini ($2 \times \text{AUC} - 1$) and KS on the hold-out and the out-of-time sample. Rates keep their Wilson intervals.
- **Alternatives considered:** DeLong's formula gives an AUC interval quickly but none for KS, which would then be a bare number; reporting no intervals would leave the out-of-time comparison resting on point estimates.
- **How to read the result:** each interval shows how far the measure could move with a different sample of the same size; with about 105 hold-out defaults, an AUC interval several points wide is expected.

### Population stability thresholds

- **Decision:** PSI of the score and of each selected field against training, read against the conventional cut-points 0.10 and 0.25, with an empty bin's share set to 0.0001.
- **Alternatives considered:** 20 score bins would leave about 5 hold-out defaults per bin and make the index noisier; a chi-square test of each distribution would mark nearly every comparison significant at these sample sizes without saying whether the shift matters.
- **How to read the result:** the cut-points are industry conventions, not a statistical test. A field's PSI shows which characteristic moved when the score's PSI is high.

### Calibration criterion

- **Decision:** on each of the hold-out and the out-of-time sample, the score is calibrated when the overall mean predicted PD lies inside the 95% Wilson interval of the observed default rate and, in at least 8 of 10 score deciles, the decile's mean predicted PD lies inside its Wilson interval.
- **Alternatives considered:** the Hosmer–Lemeshow test depends heavily on sample size and on how bands are formed, so it can reject small gaps in large samples and pass large ones when defaults are few; judging the plot by eye sets no rule in advance.
- **How to read the result:** passing on a sample means the score can be read as a 24-month PD for loans like that sample; failing means it still ranks loans, but its level is not used as a PD there. Allowing two decile misses covers the occasional miss expected from 95% intervals.

### Random hold-out

- **Decision:** 30% of the development sample (2016 and 2017 Q1–Q2, after revision 1.3), stratified on the default flag, seed 20261212, split off before any binning.
- **Alternatives considered:** a 20% hold-out leaves more training defaults (about 280) but only about 70 in the hold-out, so its AUC and calibration are measured less precisely; testing on the out-of-time sample only would not separate overfitting from a change between periods, and the Credit Risk module asks for both.
- **How to read the result:** with about 245 training and 105 hold-out defaults (estimated; counted when the samples are drawn), a drop from training to hold-out points to overfitting, and a further drop to the out-of-time sample points to a change between periods.

### Points scaling

- **Decision:** 600 points at odds of 50:1, 20 points to double the odds, the intercept spread evenly across the fields, whole points per bin.
- **Alternatives considered:** 600 at 30:1 shifts the whole scale by about 15 points and is equally valid; reporting probabilities only would drop the points table that underwriters and a credit committee use.
- **How to read the result:** 20 more points means the odds of not defaulting have doubled. The scaling is linear, so rankings, AUC, KS and calibration are the same as for the fitted model.

### Unweighted, unpenalised logistic regression

- **Decision:** maximum-likelihood logistic regression (`statsmodels` Logit) on the WoE values, with no class weights, no penalty and no resampling.
- **Alternatives considered:** balanced class weights or over-sampling defaults (copies or SMOTE) move every predicted value away from the true default rate, so the score could not be read as a probability of default without a further correction; a penalty is not needed with at most 14 binned fields and about 20 or more training defaults per field, and an unpenalised fit reports standard errors.
- **How to read the result:** predicted values are estimates of the 24-month default rate on the scale the calibration guardrail checks. The class imbalance is handled where it matters, in how the cut-off is chosen (step 3.5).

### Variable selection

- **Decision:** a fixed sequence on training loans: IV of at least 0.02 to stay; IV above 0.5 checked for leakage; of a pair with WoE correlation above 0.7 in absolute value, the higher IV is kept; fields whose coefficient has the wrong sign are removed one at a time with a refit.
- **Alternatives considered:** stepwise selection by p-value or AIC searches the training data for the best-looking set, which tends to overfit and to change with the sample; an IV floor of 0.1 would drop weak but stable fields that can still add to the score.
- **How to read the result:** every field in the score separates defaults from non-defaults on its own, carries information no other field already holds, and moves the score in the direction of its bins. LTV and CLTV (correlation 0.986 in the development-sample profile) are settled by this rule, not by choice. The 13-field cap applies the Phase 0 rule of 20 defaults per variable to the training part the model is fitted on (261 defaults), rather than to the whole development sample (373).

### Candidate fields

- **Decision:** 14 origination fields are candidates for the score, chosen before any information value is computed: each is known at application, is not an outcome of the lender's own risk decision, and does not stand in for a protected characteristic. The list stays within the Phase 0 cap of 15 candidates (300 defaults at 20 per variable).
- **Alternatives considered:** adding interest rate and property state would likely raise measured discrimination, but the rate is set partly from the risk being scored, location-based scoring is a redlining risk under US fair-lending law (Fair Housing Act; Equal Credit Opportunity Act), and 16 candidates would break the cap; using only credit score, LTV, CLTV and DTI would drop fields that pass every test.
- **How to read the result:** the score ranks applications on borrower and loan characteristics only; any difference in default by location is described, not scored.

### Binning with a fixed direction

- **Decision:** fine classing into 20 equal-size groups on training loans, then coarse classing by merging neighbours until each bin meets the minimum and the weight of evidence is monotonic; the direction for credit score, LTV, CLTV and DTI is the Phase 0 expected order. Coded fields keep one bin per code, merging small codes with the code closest in training default rate.
- **Alternatives considered:** letting the training data choose every direction would set aside a rule written before the data was read and can follow noise; equal-size bins with no direction constraint can give points that rise and fall across neighbouring bins, which fits noise and cannot be explained to a credit committee.
- **How to read the result:** each variable's points move one way across its bins. A pair of bands that is flat or reversed in training, such as LTV 61–70 and 71–80 in the post-crisis vintages, is merged rather than given points in the wrong direction.

### Minimum defaults and loans per weight-of-evidence bin

- **Decision:** at least 30 defaults and at least 5% of training loans in every bin, fixed before any binning.
- **Alternatives considered:** 20 defaults per bin allows finer bins but gives each bin a less stable weight of evidence and departs from the project's Phase 0 minimum of 30; a 5% share of loans alone would leave low-risk bins with about 15 defaults or fewer at a default rate near 0.5%.
- **How to read the result:** a bin's weight of evidence rests on at least 30 defaults, so one default more or less moves it by about 0.03. The rule caps each variable at about 8 bins when training holds about 250 defaults.

---

# AI Assistance

<!-- Principle 9: record which parts of this phase an AI tool drafted or wrote, and how each was checked against the files or outputs. One row per part; write "None" if no AI tool was used. -->

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| Method options and the text of this document | Claude drafted the options for each decision, with one recommended, and wrote the agreed text | Each method decided by the author one at a time; counts quoted from Phase 1 and Phase 2 outputs; DTI range checked against the July 2026 user guide |

---

# Exit Checklist

Proceed only when:

- [x] The remaining questions need more than description, and each has a method: questions 5 to 7 in Selected Methods
- [x] Each method is the simplest appropriate approach, with alternatives and reasons recorded: Methods Explained and Methods Considered and Not Used
- [x] Assumptions of each method stated with their status
- [x] Validation plan defined: primary comparison, how the other comparisons are handled, and random seeds
- [x] Timing of the choices relative to the Phase 2 results disclosed: dated table of 17 choices, each with what Phase 2 could have shown
- [x] Expected outputs align with the business decision: expected loss by risk band and the cut-off options for the credit policy committee
- [x] Methods Explained filled in for every method, rule or definition used in this phase
- [x] README updated: Progress, Reproducibility steps and Documentation table (no new notebook, so no new Reproducibility step)
- [x] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [x] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [x] `python3 tools/check_phase.py 3` passes (includes every notebook run from a fresh kernel): every line PASS, 12 December 2026

---

# Phase Outcome

Phase 4 builds a weight-of-evidence scorecard by unweighted logistic regression on 14 candidate fields, with bins and variables chosen by fixed rules on a 70% training sample, and tests it on a 30% hold-out and the 2017 Q3–Q4 out-of-time sample. The score is usable when its out-of-time AUC is at least 0.70 and it meets the calibration criterion. Expected loss by risk band combines its PD with one LGD and an EAD factor from training defaults, and three cut-off options are set out for the credit policy committee.
