# Phase 5 — Reporting, Communication & Publication

This document records the deliverables produced in Phase 5 and the checks made before publication. The findings and recommendation are in [executive_summary.md](executive_summary.md); the results are in [phase_04_advanced_analysis.md](phase_04_advanced_analysis.md).

<!-- Replace the paragraph above with two or three sentences: who the deliverables are for and the order they were built in (executive summary first). -->

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | In Progress |
| Started | 2026-12-12 |
| Completed | |
| Owner | Taofeek Salami |
| Branch | `phase-5-reporting` |

---

# Deliverables

| Deliverable | Audience | Location |
|-------------|----------|----------|
| Executive summary | Decision-makers | [docs/executive_summary.md](executive_summary.md) |
| README findings and charts | All readers | [README.md](../README.md); charts from `notebooks/05_report_charts.ipynb` |
| Dashboard | Decision-makers and reviewers | `tableau/mortgage_credit_risk_dashboard.twbx`; [Tableau Public](https://public.tableau.com/views/MortgageCreditRiskExpectedLoss/DB01-Cut-offOptionsandExpectedLoss) |
| Dashboard preview | All readers | `assets/dashboard_preview.png` (base case), `assets/dashboard_preview_crisis.png` (crisis) |
| Dashboard plan | Reviewers | [docs/tableau_blueprint.md](tableau_blueprint.md) |
| Presentation notes | Presenter | [docs/presentation_notes.md](presentation_notes.md) |
| Project page | All readers | [docs/index.html](index.html) |

<!-- Delete rows for deliverables the project does not have. State whether any record-level data is published. -->

---

# Publication Checks

<!-- One row per check made before the repository goes public, with its date and what it found. -->

| Check | Date | Result |
|-------|------|--------|
| Assumption register review | | |
| Secrets scan of the full Git history | | |
| Clean re-run of every notebook | | |
| Dashboard figures against the outputs | | |
| `tools/check_figures.py` and `tools/check_publication.py` | | |

---

# Issues and Resolutions

| Issue | What happened | Resolution |
|-------|---------------|------------|
| Report charts differ from the Phase 2 plan | Phase 2 carried three charts to Phase 5: vintage curves in two panels, default rate by credit-score band, and default rate with and without the forbearance rule. The README needed the Phase 4 results (calibration, cut-off options, expected loss at crisis severity) as well. | Five charts kept: the three Phase 4 results, the vintage curves in one panel (the 2016–2019 lines are grouped in light grey, so a second panel was not needed) and the credit-score chart. The forbearance comparison is not drawn; it stays a table (`p2_forbearance_effect.csv`) and goes on the project page. |
| Figures rounded twice | Checking the dashboard build, Tableau showed the out-of-time AUC's lower bound as 0.775 where the documents said 0.774. `04_scorecard.ipynb` saved its tables at 4 decimals, so later rounding started from an already rounded value. Saved at 6 decimals, the lower bound is just above 0.7745, so it rounds to 0.775; the documents' 0.774 came from formatting the 4-decimal value 0.7745, which is stored a fraction below 0.7745. The same double rounding had put option 1's accepted default rate in the documents as 0.226%; from its counts, 42 defaults among 18,629 accepted loans, it rounds to 0.225%. | `04_scorecard.ipynb` saves every result table at 6 decimals, so each document rounds once; the AUC interval corrected to 0.775–0.841 and option 1's rate to 0.225% in the README, executive summary, Phase 4 document and blueprint. `check_figures.py` finds every other figure in the new tables. |
| Dashboard review before the build | A review of the mockup found the cut-off options ambiguous (which bands are declined, referred and accepted), no loan counts, the crisis LGD not saved to any table, and the monitoring recommendation without a population or window. | `04_scorecard.ipynb` now saves loan counts in `p4_strategy_table.csv` and the crisis LGD with its basis in `p4_downturn_lgd.csv` (no existing figure changes); option labels name the bands; the executive summary's pricing and monitoring recommendations name the periods; dashboard key lines raised to 9 pt; panel text was planned at 10 pt but kept at the house style's 9 pt in the build, so the third recommendation keeps the executive summary's wording. |

---

# Lessons Learned

<!-- What worked, what to do differently, and what the playbook should change (log playbook gaps in the backlog issue). -->

-

---

# Future Opportunities

<!-- Follow-up analyses or tests the results point to. -->

-

---

# Methods Explained

<!-- The reasoning behind this phase's choices, written for a reviewer. One block per method, rule or definition; a decision record, not a tutorial. Delete the example block if the phase used none. -->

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

The project is complete only when:

## Findings

- [ ] Business objectives in PROJECT_INFO.md addressed, and every deliverable in the table complete
- [ ] Every conclusion is supported by evidence, and recommendations are actionable
- [ ] Executive summary written first; README, dashboard text and presentation built from it
- [ ] Assumptions and limitations stated in the summary, dashboard and presentation notes
- [ ] Each metric's name matches its definition
- [ ] Every external figure has a linked source

## Charts and Dashboard

- [ ] README finding charts drawn by `notebooks/05_report_charts.ipynb` and saved as `outputs/chart_*.png`, each with a row in `docs/charts.md`
- [ ] Dashboard reviewed, including Chart Integrity (zero baselines, axes, filter scope, no typed figures)
- [ ] Dashboard and report charts follow `docs/house_style.md` (1366 × 768 canvas, palette, tooltip settings), or the departure is recorded there
- [ ] Dashboard preview saved as `assets/dashboard_preview.png`, labelled as a preview and linked to the live dashboard

## Repository

- [ ] Folder structure matches the README tree; SQL scripts, notebooks, outputs and the packaged workbook committed
- [ ] Every notebook run from a restarted kernel; no debug cells or absolute local paths
- [ ] Requirements file updated, with exact versions pinned
- [ ] Raw data access documented (source, licence, checksum or warehouse snapshot); raw files not committed
- [ ] `.gitignore` verified; no credentials committed, including in the full Git history

## Publication

- [ ] `tools/check_figures.py` passes on README, project page and executive summary
- [ ] `python3 tools/check_publication.py` passes: no template comments or placeholders left, no local paths, no private notes, no unused scaffolding in the repository

## Documentation

- [ ] Methods Explained filled in for every method, rule or definition used in this phase
- [ ] README updated: Progress, Reproducibility steps and Documentation table
- [ ] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [ ] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [ ] `python3 tools/check_phase.py 5` passes (adds figures in text, the Tableau workbook and the publication check)

## Credit Risk module

- [ ] State the default definition beside the first default rate in every published surface.

---

# Phase Outcome

<!-- Two to four sentences: what was published, what the checks found, and the project's status (complete, published, ongoing). -->

---

# After the Merge

Done once the Phase 5 pull request is merged and the repository is public, in its own pull request. `check_phase.py` does not list these boxes.

- [ ] `docs/published_surfaces.md` filled in, each surface checked and dated
