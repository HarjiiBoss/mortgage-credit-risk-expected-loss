# Phase 2 — Business Analysis

This document records what was done and found during Phase 2. The business question, metrics and analysis rules are in [PROJECT_INFO.md](../PROJECT_INFO.md). All results here are descriptive: they record what the data shows and do not test whether differences are larger than chance would produce, which is Phase 4.

<!-- Replace the paragraph above with two or three sentences: what this phase set out to describe, and anything that shapes how its results should be read. Metrics are defined once, in PROJECT_INFO.md; do not copy them here. -->

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Not Started |
| Started | |
| Completed | |
| Owner | Taofeek Salami |
| Branch | `phase-2-business-analysis` |

---

# Work Done

<!-- One row per analysis step, so a reviewer can find the evidence behind every number. Say which tables the queries run against and which totals were checked against Phase 1. -->

| Step | Query | Notebook | Purpose |
|------|-------|----------|---------|
| | | | |

---

# Findings

<!-- One subsection per business question from PROJECT_INFO.md. Each finding gives the figure with its numerator and denominator, read from an output (Figures in Text). Describe, do not explain causes: "lower than", not "because". Segment, trend and unexpected observations go under the question they bear on. -->

## [Question]

---

# Charts

<!-- Each kept chart, with the finding its title states. Its relationship and chart type go in docs/charts.md (Chart Selection). -->

| Chart | Finding |
|-------|---------|
| | |

---

# Initial Recommendations

<!-- What the evidence so far points to, stated as descriptive leads (which step, which data check), not as tested conclusions. -->

-

---

# Questions for Phase 3

<!-- Questions the descriptive results cannot answer, which Phase 3 chooses methods for. -->

-

---

# Limitations

<!-- Limits on how the Phase 2 results can be read: data coverage, quality issues carried from Phase 1, measurement, and anything the descriptive comparisons do not account for. -->

-

---

# Related Documentation

- [PROJECT_INFO.md](../PROJECT_INFO.md): business question, metrics, analysis or decision rules
- [phase_01_data_preparation.md](phase_01_data_preparation.md): data quality and cleaning decisions
- [assumption_register.md](assumption_register.md)
- [charts.md](charts.md)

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

- [ ] Primary business questions answered descriptively, each finding supported by an output
- [ ] Every metric used is defined in PROJECT_INFO.md with its unit of analysis, denominator and time window
- [ ] Plausibility checks passed: row counts after every filter, joins checked against what drives them, additive totals reconcile, distinct counts not summed across groups, extreme values investigated
- [ ] Each metric's name matches its definition (rate or share, lost or at risk)
- [ ] No segment defined using the outcome is described as predicting it
- [ ] Questions for Phase 3 identified, and any need for advanced methods justified
- [ ] Methods Explained filled in for every method, rule or definition used in this phase
- [ ] README updated: Progress, Reproducibility steps and Documentation table
- [ ] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [ ] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [ ] `python3 tools/check_phase.py 2` passes (includes every notebook run from a fresh kernel)

## Credit Risk module

- [ ] Report every default rate with its numerator and denominator, and flag segments too small to trust.
- [ ] Keep late-payment measures separate from the default target. A share of borrowers with a 90+ day late payment on record is not a default rate unless default is defined that way.
- [ ] Check that rates move in the expected order across ordered bands (age, income, utilisation) and explain any band that does not.

---

# Phase Outcome

<!-- Two to four sentences: what Phase 2 found and which questions go to Phase 3. -->
