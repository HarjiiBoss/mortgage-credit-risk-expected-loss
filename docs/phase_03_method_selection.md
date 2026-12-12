# Phase 3 — Analytical Method Selection

This document records the methods chosen for Phase 4 and why. The business question, metrics and rules are in [PROJECT_INFO.md](../PROJECT_INFO.md); the descriptive results that raised these questions are in [phase_02_business_analysis.md](phase_02_business_analysis.md).

<!-- Replace the paragraph above with two or three sentences: which questions remain after Phase 2 and what makes a method necessary for them (for example, observations that are not independent). -->

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | In Progress |
| Started | 2026-12-12 |
| Completed | |
| Owner | Taofeek Salami |
| Branch | `phase-3-method-selection` |

---

# Timing of These Choices

Every choice here is made after Phase 2. Phase 2 showed default rates by band for the crisis (2006–2008) and post-crisis (2018–2019) vintages only; no default rate by predictor has been computed on the development or out-of-time samples (2016–2017). The rules fixed in Phase 0 (PROJECT_INFO.md → Analysis Rules) are not changed here unless a revision is recorded.

| Date | Choice | Phase 2 results it could draw on |
|------|--------|----------------------------------|
| 2026-12-12 | Minimum per weight-of-evidence bin: 30 defaults and 5% of training loans | None by predictor for 2016–2017; the number matches the Phase 0 minimum segment size |
| 2026-12-12 | Loans with no window month left out of the development and out-of-time samples (PROJECT_INFO.md revision 1.3) | Their count by vintage (`p2_no_window_loans.csv`); they have no observed window outcome |

---

# Selected Methods

| Question | Method | Role |
|----------|--------|------|
| 5. How well does a score built on origination fields rank and predict default? | Scorecard: weight-of-evidence binning on training loans, logistic regression on the binned variables, points scaling (settings below; further settings to follow in step 3.2) | Primary |

**Scorecard settings**

- Every weight-of-evidence bin holds at least 30 defaults and at least 5% of training loans. Bins below either minimum are merged with a neighbouring bin before any weight of evidence is used.
- The development and out-of-time samples hold only loans with at least one performance month inside their window (revision 1.3); the loans left out are counted by sample when the samples are drawn in Phase 4.

---

# Assumptions of the Methods

| Assumption | Why it matters | Status |
|------------|----------------|--------|
| | | |

---

# Validation Plan for Phase 4

<!-- Fix the first three lines before Phase 4 starts. -->

**Primary comparison:** the one comparison or model the business question rests on

**Other comparisons:** each one listed, and how they are handled (corrected together, for example Benjamini–Hochberg, or marked exploratory)

**Random seed:** the seed for every random step (sampling, bootstrap, train/test split), or "None: no random step"

| Validation Activity | Purpose |
|---------------------|---------|
| | |

<!-- Examples: reconcile the inputs with Phase 2 totals, check a library result by hand, hold-out or out-of-time evaluation, assumption checks, sensitivity checks fixed in advance. -->

---

# Methods Considered and Not Used

<!-- One line each: the method and why it was not used. -->

- **[Method]:** reason

---

# Limitations

<!-- What the chosen methods cannot do with this data (for example, no causal reading without random assignment). -->

-

---

# Methods Explained

### Minimum defaults and loans per weight-of-evidence bin

- **Decision:** at least 30 defaults and at least 5% of training loans in every bin, fixed before any binning.
- **Alternatives considered:** 20 defaults per bin allows finer bins but gives each bin a less stable weight of evidence and departs from the project's Phase 0 minimum of 30; a 5% share of loans alone would leave low-risk bins with about 15 defaults or fewer at a default rate near 0.5%.
- **How to read the result:** a bin's weight of evidence rests on at least 30 defaults, so one default more or less moves it by about 0.03. The rule caps each variable at about 8 bins when training holds about 250 defaults.

---

# AI Assistance

<!-- Principle 9: record which parts of this phase an AI tool drafted or wrote, and how each was checked against the files or outputs. One row per part; write "None" if no AI tool was used. -->

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| | | |

---

# Exit Checklist

Proceed only when:

- [ ] The remaining questions need more than description, and each has a method
- [ ] Each method is the simplest appropriate approach, with alternatives and reasons recorded
- [ ] Assumptions of each method stated with their status
- [ ] Validation plan defined: primary comparison, how the other comparisons are handled, and random seeds
- [ ] Timing of the choices relative to the Phase 2 results disclosed
- [ ] Expected outputs align with the business decision
- [ ] Methods Explained filled in for every method, rule or definition used in this phase
- [ ] README updated: Progress, Reproducibility steps and Documentation table
- [ ] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [ ] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [ ] `python3 tools/check_phase.py 3` passes (includes every notebook run from a fresh kernel)

---

# Phase Outcome

<!-- Two to four sentences: the methods chosen and what Phase 4 will run. -->
