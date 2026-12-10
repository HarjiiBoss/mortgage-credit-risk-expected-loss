# Phase 3 — Analytical Method Selection

This document records the methods chosen for Phase 4 and why. The business question, metrics and rules are in [PROJECT_INFO.md](../PROJECT_INFO.md); the descriptive results that raised these questions are in [phase_02_business_analysis.md](phase_02_business_analysis.md).

<!-- Replace the paragraph above with two or three sentences: which questions remain after Phase 2 and what makes a method necessary for them (for example, observations that are not independent). -->

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Not Started |
| Started | |
| Completed | |
| Owner | Taofeek Salami |
| Branch | `phase-3-method-selection` |

---

# Timing of These Choices

<!-- When the methods were chosen relative to the Phase 2 results, and which rules were already fixed in Phase 0 and are not changed here. Choose the standard method for the type of data, not one selected for the result. -->

---

# Selected Methods

<!-- One row per remaining question. Use the simplest method that answers it (Principle 2). Add a block below the table for any method that needs its settings explained. -->

| Question | Method | Role |
|----------|--------|------|
| | | Primary / secondary / guardrail / exploratory |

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
