# Phase 5 — Reporting, Communication & Publication

This document records the deliverables produced in Phase 5 for the credit policy committee and the head of credit risk, and the checks made before publication. The executive summary was written and approved first; the README, report charts, dashboard, project page and presentation notes reuse its wording and figures. No loan-level data is published. The results behind them are in [phase_04_advanced_analysis.md](phase_04_advanced_analysis.md).

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Complete |
| Started | 2026-12-12 |
| Completed | 2026-12-22 |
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

---

# Publication Checks

| Check | Date | Result |
|-------|------|--------|
| Assumption register review | 2026-12-22 | Each status matches the results: A-005 stays untested because the data cannot test it, and the executive summary states it as a limitation |
| Secrets scan of the full Git history | 2026-12-22 | All 83 commits, including those behind each pull request: no key, token or password pattern and no `.env`, data or database file. Every file was also searched for loan IDs: one was found in an old notebook output and removed from the history before publication (Issues, "Loan ID in an old commit") |
| Clean re-run of every notebook | 2026-12-22 | `tools/check_phase.py 5`: all five notebooks run from a fresh kernel without errors |
| Dashboard figures against the outputs | 2026-12-22 | `tools/check_twbx.py` passes; on Tableau Public the figures at both LGD scenario settings, and the tooltips of 04, 05 and 06 at Base case, match `outputs/` |
| `tools/check_figures.py` and `tools/check_publication.py` | 2026-12-22 | Every figure in the README, executive summary and project page found in the outputs; no template comments, placeholders, local paths or unused scaffolding left |

---

# Issues and Resolutions

| Issue | What happened | Resolution |
|-------|---------------|------------|
| Report charts differ from the Phase 2 plan | Phase 2 carried three charts to Phase 5: vintage curves in two panels, default rate by credit-score band, and default rate with and without the forbearance rule. The README needed the Phase 4 results (calibration, cut-off options, expected loss at crisis severity) as well. | Five charts kept: the three Phase 4 results, the vintage curves in one panel (the 2016–2019 lines are grouped in light grey, so a second panel was not needed) and the credit-score chart. The forbearance comparison is not drawn; it stays a table (`p2_forbearance_effect.csv`) and goes on the project page. |
| Figures rounded twice | Checking the dashboard build, Tableau showed the out-of-time AUC's lower bound as 0.775 where the documents said 0.774. `04_scorecard.ipynb` saved its tables at 4 decimals, so later rounding started from an already rounded value. Saved at 6 decimals, the lower bound is just above 0.7745, so it rounds to 0.775; the documents' 0.774 came from formatting the 4-decimal value 0.7745, which is stored a fraction below 0.7745. The same double rounding had put option 1's accepted default rate in the documents as 0.226%; from its counts, 42 defaults among 18,629 accepted loans, it rounds to 0.225%. | `04_scorecard.ipynb` saves every result table at 6 decimals, so each document rounds once; the AUC interval corrected to 0.775–0.841 and option 1's rate to 0.225% in the README, executive summary, Phase 4 document and blueprint. `check_figures.py` finds every other figure in the new tables. |
| More figures rounded twice | After publication, the playbook's newer `check_figures.py` looked for figures that match an output only when it is rounded twice. It found three in the Phase 4 document: the AUC's lower bound in the main row of the sensitivity table, the mean predicted PD on 180+ defaults (written twice) and the information value of original loan amount, whose total `p4_information_value.csv` saves at 4 decimals. | Corrected in the Phase 4 document to 0.773, 0.605% and 0.038, from `p4_sensitivity.csv` and the bin values in `p4_bins.csv`. No conclusion changes; the README, executive summary, project page and dashboard did not use the wrong values. A fourth was found on 23 December 2026 while building the slides: option 3's accepted share is 55.0496% (`p4_strategy_table.csv`), so it is 55.0%, not 55.1%; corrected in the Phase 4 document. |
| Dashboard review before the build | A review of the mockup found the cut-off options ambiguous (which bands are declined, referred and accepted), no loan counts, the crisis LGD not saved to any table, and the monitoring recommendation without a population or window. | `04_scorecard.ipynb` now saves loan counts in `p4_strategy_table.csv` and the crisis LGD with its basis in `p4_downturn_lgd.csv` (no existing figure changes); option labels name the bands; the executive summary's pricing and monitoring recommendations name the periods; dashboard key lines raised to 9 pt; panel text was planned at 10 pt but kept at the house style's 9 pt in the build, so the third recommendation keeps the executive summary's wording. |
| Tooltip line missing on the published dashboard | In 04, the tooltip of the dots and dashes left out the observed default rate, and the whisker's lower bound showed 1.7% instead of 1.71%. The lower bound was an axis field: it is empty on the other axis's marks, which hides the whole line, and it takes the axis format. The checker also read the "95%" in "95% interval" as a typed result. | 04 and 05 show the lower bound from a separate field, `CI Low (tooltip)`; an unused filter pill was removed from 05; the workbook was republished and each tooltip checked on Tableau Public. This project's `tools/check_twbx.py` skips the confidence level in "95% interval" and "95% Wilson interval". |
| Loan ID in an old commit | The history check before publication found one loan ID, printed with its score, in a Phase 4 version of `04_scorecard.ipynb`. The current notebook no longer printed it, but publishing the repository would have published the old commits too. | The ID was replaced in every commit and the cleaned history pushed to a new repository; commit dates and authors are unchanged, and the current files are identical. The detailed commits of each phase are kept as the tags `phase-0-history` to `phase-5-history`. |

---

# Lessons Learned

- Save result tables with more decimals than are published. Rounding a 4-decimal table a second time moved two published figures (Issues, "Figures rounded twice").
- Check charts where they will be read. Chart 2's axis label was clipped when the notebook ran on the author's machine but not in the test render, and one dashboard key line overflowed its card only on Tableau Public.
- Put the default definition in the dashboard plan. It was missing from the published dashboard and had to be added to the footer afterwards.

---

# Future Opportunities

- Add margin, funding and operating costs, to set a profit-based cut-off.
- Back-test the score on loans originated after 2019, once their 24-month outcomes are complete.
- Re-estimate loss given default as the 89 unresolved training defaults resolve.

---

# Methods Explained

### Executive summary first

- **Decision:** the executive summary was written and approved before any other reader-facing text; the README, dashboard panels, project page and presentation notes reuse its wording and figures.
- **Alternatives considered:** writing each deliverable separately, which lets wording and figures drift apart.
- **How to read the result:** a figure that appears in more than one place has one source, and `tools/check_figures.py` confirms it exists in `outputs/`.

### Report charts drawn by code

- **Decision:** the five report charts are drawn in `notebooks/05_report_charts.ipynb` from saved tables in `outputs/`; each title's figure is read from the data, and an assert stops the notebook if the finding a title states no longer holds.
- **Alternatives considered:** saving charts from the analysis notebooks, or screenshots of the dashboard, which go stale without warning.
- **How to read the result:** re-running notebook 05 redraws every chart from the current results; the dashboard images in `assets/` are previews only.

### Dashboard with one parameter and no filters

- **Decision:** one dashboard in the house style at 1366 × 768, reading only aggregated `outputs/` tables. One parameter, LGD scenario, switches loss severity between the base case and the 2006–2008 level.
- **Alternatives considered:** a second dashboard for the crisis level, which would repeat every sheet that does not change; a filter, which removes rows, while the scenario changes which value a calculation reads.
- **How to read the result:** only the expected loss card and chart change with the control. The score, its calibration and the cut-off options are the same at either severity.

---

# AI Assistance

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| `docs/executive_summary.md` | Claude drafted the summary from the Phase 2 and Phase 4 outputs | The author reviewed and approved it; `check_figures.py` finds every figure in `outputs/` |
| `notebooks/05_report_charts.ipynb` | Claude wrote the chart code from the playbook template | The author ran it from a restarted kernel, reviewed each chart and chose the changes; each title's assert passed; `check_charts.py` passes |
| `docs/tableau_blueprint.md`, the mockups and the build guide | Claude drafted the dashboard plan, two mockups and step-by-step build instructions | The author reviewed the mockups and built the dashboard; the saved workbook's XML, the published page and its tooltips were checked against `outputs/` |
| README, `docs/index.html`, `docs/presentation_notes.md` and this document | Claude drafted the text from the executive summary and the outputs | `check_figures.py`; reviewed by the author in `git diff` |

---

# Exit Checklist

The project is complete only when:

## Findings

- [x] Business objectives in PROJECT_INFO.md addressed, and every deliverable in the table complete
- [x] Every conclusion is supported by evidence, and recommendations are actionable
- [x] Executive summary written first; README, dashboard text and presentation built from it
- [x] Assumptions and limitations stated in the summary, dashboard and presentation notes
- [x] Each metric's name matches its definition
- [x] Every external figure has a linked source (none is used; every figure comes from the project's outputs)

## Charts and Dashboard

- [x] README finding charts drawn by `notebooks/05_report_charts.ipynb` and saved as `outputs/chart_*.png`, each with a row in `docs/charts.md`
- [x] Dashboard reviewed, including Chart Integrity (zero baselines, axes, filter scope, no typed figures)
- [x] Dashboard and report charts follow `docs/house_style.md` (1366 × 768 canvas, palette, tooltip settings), or the departure is recorded there
- [x] Dashboard preview saved as `assets/dashboard_preview.png`, labelled as a preview and linked to the live dashboard

## Repository

- [x] Folder structure matches the README tree; SQL scripts, notebooks, outputs and the packaged workbook committed
- [x] Every notebook run from a restarted kernel; no debug cells or absolute local paths
- [x] Requirements file updated, with exact versions pinned
- [x] Raw data access documented (source, licence, checksum or warehouse snapshot); raw files not committed
- [x] `.gitignore` verified; no credentials committed, including in the full Git history

## Publication

- [x] `tools/check_figures.py` passes on README, project page and executive summary
- [x] `python3 tools/check_publication.py` passes: no template comments or placeholders left, no local paths, no private notes, no unused scaffolding in the repository

## Documentation

- [x] Methods Explained filled in for every method, rule or definition used in this phase
- [x] README updated: Progress, Reproducibility steps and Documentation table
- [x] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [x] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [x] `python3 tools/check_phase.py 5` passes (adds figures in text, the Tableau workbook and the publication check)

## Credit Risk module

- [x] State the default definition beside the first default rate in every published surface.

---

# Phase Outcome

The executive summary, README, report charts, Tableau dashboard, project page and presentation notes are complete, and the figures in them trace to the saved outputs. The full-history secrets scan, the fresh-kernel run of every notebook, the workbook check and the publication check passed. The project is complete; the repository, project page and dashboard are public.

---

# After the Merge

Done once the Phase 5 pull request is merged and the repository is public, in its own pull request. `check_phase.py` does not list these boxes.

- [x] `docs/published_surfaces.md` filled in, each surface checked and dated
