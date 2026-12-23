# Mortgage Credit Risk & Expected Loss

An origination credit-risk analysis of US mortgages: which loans, judged on what is known when they are made, carry enough expected loss to decline or refer at a cut-off.

Built with the Data Analysis Playbook v3.16.1.

> **Status:** Complete. Project page: [taofeeksalami.com/mortgage-credit-risk-expected-loss](https://taofeeksalami.com/mortgage-credit-risk-expected-loss/)

---

# Business Problem

A lender has to decide, when a loan is originated, whether to approve it, decline it or refer it for manual review, using only what is known at that point. It needs a consistent way to rank applications by expected loss and a cut-off that states the trade-off between losses avoided and lending turned away.

# Business Question

Which loans, described only by what is known at origination, carry an expected loss high enough that a mortgage credit policy should decline them or refer them for manual review at a cut-off?

# Key Findings

Default means 90 or more days delinquent, REO acquisition, or a credit-loss termination within 24 months of the first payment date; forbearance and disaster months do not count toward 90 days.

- **The score passed the test fixed before it was built:** on 24,289 out-of-time loans (originated 2017 Q3–Q4), its AUC was 0.809 (95% interval 0.775–0.841) against a threshold of 0.70, and the mean predicted default rate fell within the observed 95% interval overall and in all 10 risk bands.
- **Declining the riskiest band and referring the next leaves an accepted default rate of 0.225%**, against 0.552% for all out-of-time loans; declining two or three bands lowers it to 0.181% or 0.112%. Declining the riskiest band alone (12.1% of out-of-time loans) would have turned away 64 of the 134 loans that defaulted within 24 months (47.8%), and 2,872 loans that did not default.
- **The level of expected loss depends on which period's losses are assumed:** loss given default is 2.53% (95% interval 1.29–4.06%), counting defaults that later paid off as zero loss; defaults that ended in a credit event alone had a median loss severity of 11.65%. At the 2006–2008 vintages' loss severity (37.5%), out-of-time expected loss rises from 0.0135% to 0.200% of original balance. The ranking of risk bands holds at either severity.
- **Population stability alone would not have warned of the crisis:** the crisis vintages' score PSI was 0.052 (stable), while their default rates (1.81–4.47%) were about three to nine times those of 2016–2017 (0.50–0.63%).

![Predicted default rate fell within the observed 95% interval in all 10 risk bands](outputs/chart_01_predicted_vs_observed_by_band.png)

![Each extra band declined lowers the accepted default rate, from 0.552% to 0.112%](outputs/chart_02_accepted_default_rate_by_option.png)

![At crisis loss severity, expected loss is 14.8 times the base case](outputs/chart_03_expected_loss_base_vs_crisis.png)

How the crisis and later vintages differ:

![2007 loans hit 4.47% by month 24; 2016–2019 loans stayed at 0.50–0.63%](outputs/chart_04_vintage_curves.png)

![In both eras the default rate falls at every credit-score step: 12.77% to 0.57% (2006–2008), 2.09% to 0.18% from 620 up (2018–2019)](outputs/chart_05_default_rate_by_credit_score.png)

**Recommendation:** choose one of the three cut-off options, sizing the refer band (about 11% of applications in each) against underwriting capacity; price with expected loss at both loss severities until more post-crisis defaults have resolved (the base-case LGD rests on 172 resolved defaults among training loans originated 2016 to 2017 Q2); and each quarter, compare that quarter's applications with the development loans for population stability (PSI) and back-test observed against predicted default rates by risk band once each quarter's loans reach 24 months since first payment. The results describe associations in these loans, not causes.

Full summary, with risks and next steps: [docs/executive_summary.md](docs/executive_summary.md)

The case for a credit policy committee in ten slides, plus backup: [docs/mortgage_credit_cut_off_slides.pdf](docs/mortgage_credit_cut_off_slides.pdf)

---

# Dashboard

[![Dashboard preview: Mortgage Credit Risk & Expected Loss, base-case loss severity](assets/dashboard_preview.png)](https://public.tableau.com/app/profile/taofeek.salami/viz/MortgageCreditRiskExpectedLoss/DB01-Cut-offOptionsandExpectedLoss)

Interactive version on Tableau Public: [Mortgage Credit Risk & Expected Loss](https://public.tableau.com/app/profile/taofeek.salami/viz/MortgageCreditRiskExpectedLoss/DB01-Cut-offOptionsandExpectedLoss). One control, LGD scenario, switches loss severity between the base case (shown) and the 2006–2008 crisis level.

---

# Approach

- **Primary metrics:** 24-month default rate; expected loss rate by risk band (expected loss as a percentage of original balance)
- **Default:** 90+ days delinquent, REO acquisition, or a credit-loss termination within 24 months of the first payment
- **Method:** vintage curves and roll rates; an origination scorecard built on loans originated 2016 to 2017 Q2, tested on a random hold-out of those loans and out of time on loans originated 2017 Q3–Q4; calibration and population stability checks; LGD and EAD from real balances and losses
- **Stack:** Python, DuckDB (SQL), Tableau

Full scoping (analysis rules, metric definitions, scope, risks and assumptions): [PROJECT_INFO.md](PROJECT_INFO.md)

---

# Dataset

| Item | Details |
|------|---------|
| Source | [Freddie Mac Single-Family Loan-Level Dataset](https://www.freddiemac.com/research/datasets/sf-loanlevel-dataset), sample files |
| Contents | 50,000 randomly sampled loans per origination year for 2006–2008 and 2016–2019: origination details and monthly performance, with realised losses for loans that ended in a credit event |
| Licence | Freddie Mac dataset terms: personal or internal use; code and aggregated results may be published, the data may not be re-posted |
| Size | 14 pipe-delimited text files, about 2.2 GB |

The data is not stored in this repository. See Reproducibility for how to obtain it.

---

# Progress

- [x] Phase 0 — Scoping & Project Setup
- [x] Phase 1 — Data Loading, Cleaning & Exploration
- [x] Phase 2 — Business Analysis
- [x] Phase 3 — Analytical Method Selection
- [x] Phase 4 — Advanced Analytics & Modelling
- [x] Phase 5 — Reporting, Communication & Publication

---

# Reproducibility

1. Clone the repository and create the environment:
   ```bash
   git clone <repository-url>
   cd mortgage-credit-risk-expected-loss
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r requirements.txt
   ```
2. Register with Freddie Mac and download the sample files for 2006, 2007, 2008, 2016, 2017, 2018 and 2019 from the [Single-Family Loan-Level Dataset](https://www.freddiemac.com/research/datasets/sf-loanlevel-dataset) page. Unzip each `sample_YYYY.zip` into `data/raw/sample_YYYY/`, then check the files against the committed checksums: `cd data/raw && shasum -a 256 -c SHA256SUMS.txt`.
3. Create the processed-data folder if it is missing (empty folders are not committed): `mkdir -p data/processed`.
4. Start Jupyter from the same environment (`jupyter lab`) and run, each with Kernel → Restart Kernel and Run All Cells: `notebooks/01_data_loading.ipynb` (checksums and the raw layer in `data/processed/freddie_sflld.duckdb`), then `notebooks/02_cleaning_eda.ipynb` (checks and the clean layer). Both run the SQL in `sql/01_data_preparation.sql` step by step.
5. Run `notebooks/03_business_analysis.ipynb` the same way. It runs `sql/02_business_analysis.sql` step by step, saves the Phase 2 tables to `outputs/` (`p2_` files) and ends with checks that re-read them.
6. Run `notebooks/04_scorecard.ipynb` the same way. It runs `sql/03_modelling.sql` step by step, draws the training, hold-out and out-of-time samples (seed 20261212), builds and validates the application score, and saves aggregated results to `outputs/` (`p4_` files). The bootstraps make it take a few minutes.
7. Run `notebooks/05_report_charts.ipynb` the same way. It reads only the saved `outputs/` tables, checks each chart title's finding with an assert, and saves the five report charts as `outputs/chart_*.png`.

---

# Repository Structure

```text
mortgage-credit-risk-expected-loss/
├── assets/            # Images used in documentation
├── data/
│   ├── raw/           # Downloaded data (not committed)
│   └── processed/     # Cleaned outputs (not committed)
├── docs/              # Phase documents, registers, notes and the project page (index.html)
├── notebooks/         # Jupyter notebooks, run in numbered order
├── outputs/           # Finished charts (chart_*.png) and result tables
├── sql/               # SQL scripts, run in numbered order
├── tableau/           # Dashboard files
├── tools/             # Check tools copied from the Data Analysis Playbook
├── PROJECT_INFO.md    # Project charter
├── README.md
└── requirements.txt
```

---

# Documentation

| Document | Purpose |
|----------|---------|
| [PROJECT_INFO.md](PROJECT_INFO.md) | Project charter: question, analysis rules, metrics, scope, risks |
| [docs/phase_00_setup.md](docs/phase_00_setup.md) | Phase 0 record: setup, decisions, issues and exit checklist |
| [docs/phase_01_data_preparation.md](docs/phase_01_data_preparation.md) | Phase 1 record: loading, structural checks, cleaning, reconciliation and exploration |
| [docs/phase_02_business_analysis.md](docs/phase_02_business_analysis.md) | Phase 2 record: default rates by vintage and band, vintage curves, roll rates, late payments, the forbearance rule's effect and losses |
| [docs/phase_03_method_selection.md](docs/phase_03_method_selection.md) | Phase 3 record: scorecard, validation plan, expected loss and cut-off methods, fixed before any model |
| [docs/phase_04_advanced_analysis.md](docs/phase_04_advanced_analysis.md) | Phase 4 record: the application score, its validation, expected loss by risk band, cut-off options and sensitivity checks |
| [docs/phase_05_reporting.md](docs/phase_05_reporting.md) | Phase 5 record: deliverables, publication checks and exit checklist |
| [docs/executive_summary.md](docs/executive_summary.md) | Findings, recommendations, risks and next steps for decision-makers |
| [docs/presentation_notes.md](docs/presentation_notes.md) | A 10-minute briefing for the credit policy committee, with likely questions |
| [docs/mortgage_credit_cut_off_slides.pdf](docs/mortgage_credit_cut_off_slides.pdf) | The slides for a credit policy committee: three cut-off options, what each costs, and the limits |
| [docs/tableau_blueprint.md](docs/tableau_blueprint.md) | Dashboard plan: sheets, sources, layout and parameter |
| [docs/charts.md](docs/charts.md) | Register of every kept chart: relationship, chart type and title |
| [docs/house_style.md](docs/house_style.md) | Colours, fonts and layout for the charts and dashboard, and this project's departures |
| [docs/data_dictionary.md](docs/data_dictionary.md) | Definition of every column |
| [docs/cleaning_log.md](docs/cleaning_log.md) | Every change between the raw and clean data |
| [docs/project_glossary.md](docs/project_glossary.md) | Terms used in the project |
| [docs/assumption_register.md](docs/assumption_register.md) | Assumptions and their validation status |
| [docs/security_notes.md](docs/security_notes.md) | Security checks and data handling |
| [docs/documentation_index.md](docs/documentation_index.md) | Index of all project documents |
| [docs/published_surfaces.md](docs/published_surfaces.md) | Every place the findings appear outside this repository |

---

# License

The code and documentation in this repository are released under the MIT License. The Freddie Mac data is not included and is subject to Freddie Mac's dataset terms: personal or internal use, with aggregated results publishable and no re-posting of the data.
