# Phase 4 — Advanced Analytics & Modelling

This document records the analyses run in Phase 4 and their results. The methods and their justification are in [phase_03_method_selection.md](phase_03_method_selection.md); the rules are in [PROJECT_INFO.md](../PROJECT_INFO.md).

<!-- Replace the paragraph above with two or three sentences: what was run and what decision it informs. -->

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | In Progress |
| Started | 2026-12-12 |
| Completed | |
| Owner | Taofeek Salami |
| Branch | `phase-4-advanced-analysis` |

---

# Work Done

| Section | Analysis | Method |
|---------|----------|--------|
| Modelling Population (`04_scorecard.ipynb`; `sql/03_modelling.sql` step 1) | Development and out-of-time loans with an observed window month; 440 development and 20 out-of-time loans left out under revision 1.3 (`p4_population_counts.csv`) | Sample sizes reconciled with Phase 1 (`sample_counts.csv`) before the exclusion |
| Random Hold-Out (`04_scorecard.ipynb`) | 70,677 development loans split into training (49,473 loans, 261 defaults) and hold-out (21,204 loans, 112 defaults); out-of-time 24,289 loans, 134 defaults (`p4_part_counts.csv`) | 30% stratified on the default flag, seed 20261212, loans sorted by `loan_id` first; checked: every loan in one part, 70/30 split, training and hold-out default rates equal (0.528%) |

---

# Decision

<!-- The outcome the rules fixed in Phase 0 give, in one or two sentences, including "collect more evidence" where that is the result. -->

---

# Results

<!-- One subsection per question, primary first. Effect sizes with confidence intervals before p-values; practical significance against the threshold set in advance; corrected and exploratory comparisons kept apart. -->

## [Primary question]

## Model (predictive models only)

<!-- Delete this subsection if no predictive model was built. Otherwise: features and how each was built, held-out or out-of-time performance (AUC or Gini with recall and precision at the threshold used), and calibration. -->

---

# Robustness and Sensitivity

<!-- Every check from the Validation Plan, reported whatever its result. Sensitivity checks do not replace the main result. -->

| Analysis | Result | Same decision? |
|----------|--------|----------------|
| | | |

---

# Limitations

## Validity

<!-- Assumptions the results depend on that the data cannot confirm, each with its register ID. -->

-

## What the Results Do Not Show

<!-- What a reader might take from the results that they do not support: causes, effects of a change, outcomes outside the data. -->

-

---

# Methods Explained

<!-- The reasoning behind this phase's choices, written for a reviewer such as a hiring manager or a client's analyst (Playbook Part V → Reasoning in the Project Files). One block per method, rule or definition; state each point once, plainly. This is a decision record, not a tutorial: background on how a method works belongs in analyst-knowledge-base. Delete the example block if the phase used none. -->

### [Method, rule or definition]

- **Decision:** what was used, with its settings
- **Alternatives considered:** and why they were not used
- **How to read the result:** what the output means for the business question, and its limits

---

# AI Assistance

<!-- Principle 9: record which parts of this phase an AI tool drafted or wrote, and how each was checked against the files or outputs. One row per part; write "None" if no AI tool was used. -->

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| | | |

---

# Exit Checklist

Proceed only when:

- [ ] Methods run as selected in Phase 3, with inputs reconciled to Phase 2
- [ ] Library results checked by a manual calculation or a second method
- [ ] Effect sizes reported with confidence intervals, not p-values alone
- [ ] Practical significance stated against the threshold set in advance
- [ ] Multiple comparisons handled: primary comparison fixed in advance, others marked exploratory or corrected
- [ ] No split or filter on a variable measured after assignment (experiments)
- [ ] Predictive inputs were known before the outcome; performance measured on held-out data (predictive models)
- [ ] Random seeds set for every random step
- [ ] Robustness and sensitivity checks reported whatever their result
- [ ] Assumption register updated; validity limits and what the results do not show documented
- [ ] Findings supported by evidence, with business implications explained and ready for stakeholder communication
- [ ] Methods Explained filled in for every method, rule or definition used in this phase
- [ ] README updated: Progress, Reproducibility steps and Documentation table
- [ ] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [ ] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [ ] `python3 tools/check_phase.py 4` passes (includes every notebook run from a fresh kernel)

## Credit Risk module

- [ ] Split the data before designing bins, cut-offs, tiers or overrides, and design them on the training part only. Rules set on all the data make the test-set result optimistic.
- [ ] When the data has dates, validate on a later period (out-of-time) as well as a random hold-out.
- [ ] Report AUC and Gini with the confusion matrix, recall and precision at the threshold used, and check calibration before calling any score a probability of default. Class weighting changes the scores' scale.
- [ ] Compute expected loss (PD × LGD × EAD) only from real balances and losses. Measure LGD only on defaults that have been resolved.
- [ ] A tier or profile built by looking at who defaulted describes past default; it is not a prediction (Principle 4 → Predictive Claims).

---

# Phase Outcome

<!-- Two to four sentences: the decision, how firmly the checks support it, and what Phase 5 reports. -->
