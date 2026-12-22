# Project Glossary

Terms used in this project's documentation, code and findings. Definitions are written for this project.

---

# Glossary

| Term | Category | Definition | Notes |
|------|----------|------------|------|
| Cut-off | Business | The score below which an application is declined or referred | Set in Phase 4 on training data |
| Expected loss rate | Business | Expected credit loss on the loans in a risk band as a percentage of their original balance | A 24-month figure; an input to pricing, not a price |
| Accepted default rate | Business | Share of accepted loans that defaulted within the outcome window | Referred loans are not counted as accepted |
| Refer band | Business | Scores just above the decline cut-off, sent for manual review | Width set with the cut-off |
| Actual Loss | Dataset | Freddie Mac's realised loss on a loan after property disposition | Filled for Zero Balance Codes 02, 03, 09, 15; excludes modification costs |
| Current Loan Delinquency Status | Dataset | Months delinquent, counted from the due date of the last paid instalment: 00 current, 01 30–59 days, 02 60–89, 03 90–119 and so on; RA REO acquisition; XX not available | |
| First Payment Date | Dataset | Month the first scheduled payment is due | The outcome window is counted from it |
| Month on book | Dataset | Months since the First Payment Date, 1 in the first payment month | `clean_performance.month_on_book` |
| Relief Refinance | Dataset | A refinance of an existing Freddie Mac loan under its Relief Refinance programme (HARP Indicator Y) | Descriptive only in this project |
| REO | Dataset | Real estate owned: a property the lender has taken back | Status RA; Zero Balance Code 09 is its sale |
| UPB | Dataset | Unpaid principal balance | Current Actual UPB is rounded to $1,000 in a loan's first six months |
| Vintage | Dataset | Loans grouped by origination year | Each sample file holds one vintage |
| Zero Balance Code | Dataset | Why a loan left the data: 01 prepaid or matured, 02 third-party sale, 03 short sale or charge-off, 09 REO disposition, 15 whole loan sale, 16 reperforming loan sale, 96 defect | |
| Clean layer | Technical | The typed, flagged tables later phases read (`clean_loans`, `clean_performance`); no raw row is dropped | Built in `sql/01_data_preparation.sql` |
| DuckDB | Technical | An analytical SQL engine that runs inside Python and stores a database in one file | `data/processed/freddie_sflld.duckdb`, not committed |
| AUC and Gini | Analytical | AUC (area under the ROC, or receiver operating characteristic, curve) is the probability that a defaulted loan scores riskier than a non-defaulted one; Gini = 2 × AUC − 1 | |
| Calibration | Analytical | Agreement between predicted and observed default rates | A guardrail before any score is called a probability of default |
| Default | Analytical | 90+ days delinquent, REO acquisition, or a credit-loss termination, within the outcome window | Full rule in PROJECT_INFO.md → Analysis Rules |
| Development sample | Analytical | Loans the score is built on | 2016 and 2017 Q1–Q2 after the minimum-defaults fallback |
| EAD | Analytical | Exposure at default: the balance owed in the first default month | |
| KS | Analytical | Kolmogorov–Smirnov statistic: the largest gap between the cumulative score distributions of defaulted and non-defaulted loans | Reported with AUC, not instead of it |
| Leakage | Analytical | A predictor that would not be known when the decision is made | Fields on the Phase 1 leakage list are never predictors |
| LGD | Analytical | Loss given default: Actual Loss ÷ EAD on resolved defaults | Exposure-weighted |
| "Not available" category | Analytical | A band of its own for the user guide's "Not Available" codes, never imputed | Flags `<field>_na` in `clean_loans` |
| Out-of-time sample | Analytical | Loans from a later period used to test a score built on earlier loans | 2017 Q3–Q4 loans in this project, after the minimum-defaults fallback |
| Outcome window | Analytical | The period in which default is counted | First Payment Date to 23 months after it |
| PD | Analytical | Probability of default within the outcome window | Only claimed for a calibrated score |
| PSI | Analytical | Population stability index: how far a distribution has shifted from the development sample | |
| Resolved default | Analytical | A default whose outcome is known: a credit-loss termination with Actual Loss, or a payoff after default | |
| Roll rate | Analytical | Share of loans moving from one arrears bucket to another between consecutive months | |
| Wilson interval | Analytical | A confidence interval for a proportion that behaves well for low rates and small counts | 95% on every default rate |
| Cumulative vintage default rate | Analytical | For one vintage, the share of its loans that have defaulted by each month after the First Payment Date | Months 1–24; drawn as vintage curves |
| Era | Analytical | Vintages grouped for description: crisis (2006–2008), modelling vintages (2016–2017), post-crisis descriptive (2018–2019) | Phase 2 band tables use the crisis and post-crisis eras only |
| Late-payment rate | Analytical | Share of loans 60 or more days delinquent at least once in the outcome window | Not a default rate; includes loans that cured |
| Back-test | Analytical | Comparing the default rates a score predicted with those later observed | Recommended each quarter, once loans reach 24 months since first payment |
| Strategy table | Analytical | For each cut-off option, the declined, referred and accepted shares, the accepted default rate and the expected loss it moves out of the accepted book | Three options in this project; the credit policy committee chooses |
| Sensitivity check | Analytical | The main result re-run with one assumption changed, to show whether the conclusion depends on it | Four checks, fixed before the samples were drawn |
| Application score | Analytical | The points score this project builds from origination fields; higher means lower risk | Not the borrower's credit score, which is one of its inputs |
| Weight of evidence (WoE) | Analytical | For one bin, the log of the ratio of its share of non-defaults to its share of defaults | Put on each field's bins before the logistic regression |
| Information value (IV) | Analytical | How well one binned field separates defaults from non-defaults on its own | Fields below 0.02 are not used |
| Points to double the odds (PDO) | Analytical | The points added to the score when the odds of not defaulting double | 20 in this project |
| Risk band | Analytical | One of 10 equal-size bands of the application score, fixed on training loans | Expected loss and the cut-off options are reported by risk band |
| Downturn LGD | Analytical | Loss given default measured in a stressed period | The crisis vintages' LGD, used as a sensitivity |
| EAD factor | Analytical | Total EAD ÷ total original balance over training defaults | Applied to a loan's original balance to give its EAD at origination |
| Exposure-weighted LGD | Analytical | Total Actual Loss ÷ total EAD over resolved defaults, so larger loans count more | Reported with the median LGD |
