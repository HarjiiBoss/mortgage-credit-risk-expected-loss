# Phase 0 — Scoping & Project Setup

This document records what was done and decided during Phase 0. The scoping decisions themselves (business question, analysis rules, metrics, scope, risks and assumptions) are kept in [PROJECT_INFO.md](../PROJECT_INFO.md) so they exist in one place only.

---

# Phase Status

| Field | Value |
|--------|-------|
| Status | Complete |
| Started | 2026-12-10 |
| Completed | 2026-12-11 |
| Owner | Taofeek Salami |
| Branch | `phase-0-scoping` |

---

# Decisions Made

| Decision | Where it is recorded |
|----------|----------------------|
| Question and decision: decline or refer at an origination cut-off, with expected loss by risk band as an input to pricing | PROJECT_INFO.md → Primary Business Question |
| What is covered and what is out of scope | PROJECT_INFO.md → Scope |
| Default: 90+ days, REO acquisition, or a credit-loss termination (codes 02, 03, 09, 15) | PROJECT_INFO.md → Analysis Rules → Default |
| Observation point at origination; 24-month window from First Payment Date | PROJECT_INFO.md → Analysis Rules → Observation point and outcome window |
| Loans ending early without default count as not defaulted; forbearance and disaster months do not count toward 90+ | PROJECT_INFO.md → Analysis Rules → Loans that end early; Forbearance and disaster months |
| Unit is the loan; code 96 defects excluded; Relief Refinance loans descriptive only | PROJECT_INFO.md → Analysis Rules → Unit; Population exclusions |
| EAD, LGD and resolved default | PROJECT_INFO.md → Analysis Rules → EAD; LGD; Resolved default |
| Development 2016, out-of-time 2017, with a minimum-defaults fallback | PROJECT_INFO.md → Analysis Rules → Development and out-of-time samples |
| Minimum segment size and Wilson intervals | PROJECT_INFO.md → Analysis Rules → Minimum segment size |
| Descriptive band edges and expected order | PROJECT_INFO.md → Analysis Rules → Descriptive bands |
| What was seen before the rules were set | PROJECT_INFO.md → Analysis Rules → Blinding |
| Twelve metrics and their roles | PROJECT_INFO.md → Planned Success Metrics |
| Framing as a lender's credit-risk team; stakeholders as roles | PROJECT_INFO.md → Business Context; Stakeholders |
| No formal hypothesis tests; experiment-only Decision Rules section removed | This document → Issues and Resolutions |

---

# Environment Setup

| Component | Setting |
|-----------|---------|
| Repository | `mortgage-credit-risk-expected-loss`, created with `new_project.py` from Playbook v3.16.1 with `--module credit-risk` and `--extra-packages duckdb` |
| Branching | Work on `phase-N-description` branches, merged into `main` by pull request |
| Python | 3.13.9 in a project virtual environment (`.venv`), packages from `requirements.txt` |
| Database / warehouse | DuckDB 2.0.1, run inside the Python process; database file `data/processed/freddie_sflld.duckdb`, ignored by Git (`data/processed/*`) |
| Authentication | None for the data: local files linked into `data/raw/` |
| Configuration | None: the project reads no settings or credentials (configuration files removed in Phase 2) |
| Connection test | 11 December 2026: `duckdb.connect` opened `data/processed/freddie_sflld.duckdb` and `SELECT 1` returned `[(1,)]` (DuckDB 2.0.1); `git check-ignore` confirms the file is ignored |

---

# Issues and Resolutions

| Issue | What happened | Resolution |
|-------|---------------|------------|
| Repository named after the module | In Playbook v3.16.0, `new_project.py --module` named the GitHub repository `credit-risk` (seen in the dry run) | Logged in issue #2; fixed in Playbook v3.16.1, and the project was scaffolded from v3.16.1 |
| SQL engine package not added | The template `requirements.txt` has no DuckDB, and the Quick Start does not say how to add it for a file-based project | Added with `--extra-packages duckdb`; gap logged in issue #2 |
| No playbook version in the charter | The PROJECT_INFO template has no field for the playbook version | Playbook row added to Project Overview; logged in issue #2 |
| Experiment-only sections | The charter template carries Decision Rules and Hypotheses for experiments | Both removed: the project is observational and plans no formal tests |
| EAD at termination | While defining the EAD metric, the first EAD rule did not cover loans whose first default month is their termination month, when the balance is removed | Rule amended before any data was read to use Zero Balance Removal UPB in that month |
| Connection test failed on the first run | The check used `.fetchone()` on a query result; DuckDB 2.0 removed it from relations | Re-run with `.fetchall()`; notebooks use `.fetchall()` or `.df()` |

---

# Methods Explained

### Default definition and outcome window

- **Decision:** a loan defaults at the first of: 90 or more days delinquent, REO acquisition, or termination with a credit-loss code (02, 03, 09, 15), within 24 months from First Payment Date. Loans that pay off or are sold as reperforming without an earlier default count as not defaulted.
- **Alternatives considered:** 180 days delinquent matches loss more closely but gives fewer events and departs from the 90-day standard most lenders report against; credit events alone are rare and late. A 12-month window misses most mortgage default; a 36-month window would carry 2017 loans into 2020. Excluding loans that pay off early would raise the default rate.
- **How to read the result:** every default rate in the project is a 24-month rate on this definition, so rates are comparable across vintages and bands but are not lifetime rates.

### Forbearance and disaster months

- **Decision:** months flagged for forbearance or disaster-related delinquency do not count toward the 90-day condition; credit events and REO acquisition still count.
- **Alternatives considered:** counting every 90-day month would measure enrolment in the 2020–21 relief programmes; reporting the exclusion only as a sensitivity check would leave that effect in the headline rates.
- **How to read the result:** 2018–2019 rates exclude relief-programme arrears; the number of loans the rule reclassifies is reported, and forbearance before January 2014 cannot be identified.

### Population and samples

- **Decision:** the unit is the loan; loans with a confirmed defect before any credit event are excluded; Relief Refinance loans are described but not used to build or test the score. The score is built on 2016 loans and tested on a random hold-out and on 2017 loans, with a fallback if 2016 has fewer than 300 defaults.
- **Alternatives considered:** pooling 2016–2017 and testing on 2018 would test under pandemic conditions; building on crisis vintages would model lending that a current cut-off does not govern.
- **How to read the result:** out-of-time results show how the score holds one year later under comparable conditions; crisis and later vintages show population shift, not score performance.

### Exposure, loss and resolved defaults

- **Decision:** EAD is the balance in the first default month (the removal balance when that month is the termination); LGD is Actual Loss ÷ EAD on resolved defaults, exposure-weighted; a default is resolved when it ends in a credit-loss termination with a recorded loss, or pays off after default at a loss of 0.
- **Alternatives considered:** dividing by the removal balance would leave EAD and LGD on different bases; adding modification costs would mix a published figure with a constructed one; leaving out defaults that paid off would overstate LGD.
- **How to read the result:** PD × LGD × EAD reconciles to recorded losses; LGD excludes modification costs and rests on resolved defaults, which may differ from those still unresolved (A-005).

### Segment size and descriptive bands

- **Decision:** a segment with fewer than 30 defaults or 300 loans is flagged; every rate carries a 95% Wilson interval. Bands use fixed underwriting thresholds, with the expected order written before any rate is seen.
- **Alternatives considered:** a loan-count rule alone ignores how low mortgage default rates are; quintile bands would carry no meaning for a credit committee and would shift between vintages.
- **How to read the result:** flagged segments are shown but not ranked; a band out of the expected order is explained, not smoothed away.

---

# AI Assistance

| Part | What the AI tool did | How it was checked |
|------|----------------------|--------------------|
| Scope and workflow guide | Drafted the scope and the Project 12 workflow guide, with options for each decision | The author chose the framing and made four changes to the scope (decline or refer, the forbearance item, the out-of-time item, the publishing line) and moved knowledge-base references out of the public repository |
| Analysis Rules, metric blocks and assumption register | Set out options and trade-offs for each rule, drafted the wording, and wrote the agreed text into `PROJECT_INFO.md` and `docs/assumption_register.md` | Each option was chosen by the author, several with corrections (credit-loss codes, window wording, A-002, the forbearance reason, the risks and constraints); each change was listed by section, read in `git diff` and committed by the author |
| Dataset documentation facts | Read the July 2026 user guide for status codes, zero-balance codes, loss fields and flag dates | Recorded as documentation-based; each is checked against the data in Phase 1 |
| Prior exposure check | Searched earlier chats for data rows seen before the rules were set | The author confirmed no other file was opened and no published rates were read |
| Scaffolding check | Read the dry run and `new_project.py`, and found the module loop renaming the repository | The author fixed it in Playbook v3.16.1 and the dry run was repeated |
| Connection test command | Wrote the DuckDB connection check | It failed on DuckDB 2.0.1 (`.fetchone()` removed); the author ran the corrected command and confirmed the output |
| Supporting documents | Drafted the security notes, glossary, documentation index and README sections from the agreed decisions | The author corrected the glossary (AUC and KS spelled out) and the reproducibility step (unzipping), and reviewed each file in `git diff` |
| This document | Drafted the text from the agreed decisions and the commit history | Reviewed by the author in `git diff` before commit |

---

# Exit Checklist

## Business

- [x] Business problem clearly defined: PROJECT_INFO.md → Business Problem
- [x] Business question documented: PROJECT_INFO.md → Primary Business Question
- [x] Success criteria agreed: PROJECT_INFO.md → Success Criteria
- [x] Stakeholders identified: PROJECT_INFO.md → Stakeholders (roles, not a real organisation)
- [x] Project scope established: PROJECT_INFO.md → Scope
- [x] Decision rules set before data access (experiments) (not applicable: observational project, no randomised change)
- [x] Analysis rules set before any outcome data, each with its reason (observational projects): PROJECT_INFO.md → Analysis Rules, committed 10–11 December 2026 before any outcome data was computed (Blinding)

## Data

- [x] Required dataset identified: PROJECT_INFO.md → Available Data
- [x] Data ownership and licence confirmed: Freddie Mac dataset terms recorded in PROJECT_INFO.md → Available Data and docs/security_notes.md
- [x] Data availability verified: all 14 files present and their SHA-256 checksums matched (`new_project.py`, 10 December 2026)

## Technical

- [x] Repository structure created: `new_project.py`, Playbook v3.16.1
- [x] Development environment configured: `.venv` with Python 3.13.9 and `requirements.txt`
- [x] Version control initialised and pushed: private repository, `phase-0-scoping` pushed
- [x] Database connection verified: DuckDB 2.0.1, 11 December 2026 (Environment Setup)

## Documentation

- [x] PROJECT_INFO.md completed
- [x] README initialised: Progress, Reproducibility steps and Documentation table
- [x] `docs/documentation_index.md` statuses and dates, and `docs/project_glossary.md` terms, updated
- [x] Phase documentation updated
- [x] Assumption register started: A-001 to A-005
- [x] Security notes started
- [x] Methods Explained filled in for every method, rule or definition used in this phase
- [x] AI Assistance filled in: what each AI tool did and how it was checked (Principle 9)
- [x] `python3 tools/check_phase.py 0` passes: 11 December 2026, all checks PASS

## Credit Risk module

- [x] Define default before looking at default rates: the event (for example 90+ days past due, charge-off or repossession), the observation point and the outcome window. Write it into `PROJECT_INFO.md`; every rate in the project uses it. PROJECT_INFO.md → Analysis Rules → Default; Observation point and outcome window
- [x] Name the unit (borrower, loan or account) and the population exclusions. PROJECT_INFO.md → Analysis Rules → Unit; Population exclusions
- [x] List the money fields the data has (balance, limit, recoveries, losses). Without them, say in the charter that expected loss cannot be computed, rather than building a proxy and calling it exposure. PROJECT_INFO.md → Available Data → Money fields; expected loss can be computed

---

# Phase Outcome

Phase 0 fixed the question, scope, default definition, outcome window, population, samples, size rules, band edges, twelve metrics and the blinding statement in PROJECT_INFO.md before any outcome data was computed; the dated commits on `phase-0-scoping`, kept as the tag `phase-0-history`, show the order. DuckDB is set up and the dataset checksums match. Five data assumptions (A-001 to A-005) are open and are checked in Phase 1 and Phase 2. The project is ready for Phase 1.
