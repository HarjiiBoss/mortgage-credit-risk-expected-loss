# Phase 0 — Scoping & Project Setup

This document records what was done and decided during Phase 0. The scoping decisions themselves (business question, hypotheses, metrics, decision rules, scope, risks and assumptions) are kept in [PROJECT_INFO.md](../PROJECT_INFO.md) so they exist in one place only.

<!-- Record what happened here and link to PROJECT_INFO.md for the decisions. Do not copy charter content into this file. -->

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Not Started |
| Started | |
| Completed | |
| Owner | Taofeek Salami |
| Branch | `phase-0-scoping` |

---

# Decisions Made

<!-- One row per decision. State the decision in one line and point to the section of PROJECT_INFO.md that holds it. -->

| Decision | Where it is recorded |
|----------|----------------------|
| | PROJECT_INFO.md → |

<!-- For experiments, state whether all decision rules were set before the dataset was downloaded or examined. -->

---

# Environment Setup

| Component | Setting |
|-----------|---------|
| Repository | `mortgage-credit-risk-expected-loss`, created with `new_project.py` from Playbook v3.16.1 |
| Branching | Work on `phase-N-description` branches, merged into `main` by pull request |
| Python | Version in a project virtual environment (`.venv`), packages from `requirements.txt` |
| Database / warehouse | |
| Authentication | |
| Configuration | `.env` (not committed) holds local settings. `.env.example` is committed as a template |
| Connection test | |

---

# Issues and Resolutions

<!-- Problems met during setup and how each was resolved. Delete the row if there were none. -->

| Issue | What happened | Resolution |
|-------|---------------|------------|
| | | |

---

# Concept Notes

<!-- Short explanations of concepts used for the first time in this project, written for a reader who has not met them. Delete this section if not needed. -->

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

## Business

- [ ] Business problem clearly defined
- [ ] Business question documented
- [ ] Success criteria agreed
- [ ] Stakeholders identified
- [ ] Project scope established
- [x] Decision rules set before data access (experiments) (not applicable: observational project, no randomised change)
- [ ] Analysis rules set before any outcome data, each with its reason (observational projects)

## Data

- [ ] Required dataset identified
- [ ] Data ownership and licence confirmed
- [ ] Data availability verified

## Technical

- [ ] Repository structure created
- [ ] Development environment configured
- [ ] Version control initialised and pushed
- [ ] Database connection verified

## Documentation

- [ ] PROJECT_INFO.md completed
- [ ] README initialised: Progress, Reproducibility steps and Documentation table
- [ ] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [ ] Phase documentation updated
- [ ] Assumption register started
- [ ] Security notes started
- [ ] Methods Explained filled in for every method, rule or definition used in this phase
- [ ] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [ ] `python3 tools/check_phase.py 0` passes

## Credit Risk module

Method detail: analyst-knowledge-base `04-credit-risk/`.

- [ ] Define default before looking at default rates: the event (for example 90+ days past due, charge-off or repossession), the observation point and the outcome window. Write it into `PROJECT_INFO.md`; every rate in the project uses it.
- [ ] Name the unit (borrower, loan or account) and the population exclusions.
- [ ] List the money fields the data has (balance, limit, recoveries, losses). Without them, say in the charter that expected loss cannot be computed, rather than building a proxy and calling it exposure.

---

# Phase Outcome

<!-- Two to four sentences: what Phase 0 settled and whether the project is ready for Phase 1. Note any checklist item moved to a later phase and why. -->
