# Mortgage Credit Risk & Expected Loss

An origination credit-risk analysis of US mortgages: which loans, judged on what is known when they are made, carry enough expected loss to decline or refer at a cut-off.

Built with the Data Analysis Playbook v3.16.1.

> **Status:** Phase 4 complete. Phase 5 (reporting and publication) is next; findings will be added when the project is complete.

---

# Business Problem

A lender has to decide, when a loan is originated, whether to approve it, decline it or refer it for manual review, using only what is known at that point. It needs a consistent way to rank applications by expected loss and a cut-off that states the trade-off between losses avoided and lending turned away.

# Business Question

Which loans, described only by what is known at origination, carry an expected loss high enough that a mortgage credit policy should decline them or refer them for manual review at a cut-off?

---

# Approach

- **Primary metrics:** 24-month default rate; expected loss rate by risk band (expected loss as a percentage of original balance)
- **Default:** 90+ days delinquent, REO acquisition, or a credit-loss termination within 24 months of the first payment
- **Method:** vintage curves and roll rates; an origination scorecard built on 2016 loans and tested on a random hold-out and on 2017 loans; calibration and population stability checks; LGD and EAD from real balances and losses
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
- [ ] Phase 5 — Reporting, Communication & Publication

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

---

# Repository Structure

```text
mortgage-credit-risk-expected-loss/
├── assets/            # Images used in documentation
├── data/
│   ├── raw/           # Downloaded data (not committed)
│   └── processed/     # Cleaned outputs (not committed)
├── docs/              # Phase documents, registers and notes
├── notebooks/         # Jupyter notebooks, run in numbered order
├── outputs/           # Finished charts (chart_*.png) and result tables
├── reports/           # Written reports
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
