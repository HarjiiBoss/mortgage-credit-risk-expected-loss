# Assumption Register

This register tracks every significant assumption in the project, from when it is made until it is validated, revised or retired. The Phase 0 snapshot is in [PROJECT_INFO.md](../PROJECT_INFO.md) → Initial Assumptions; this register is the version kept up to date. A status changes only after the check has actually been carried out.

<!-- Keep assumptions separate from observations. Each status entry gives the date and the evidence, for example the query or notebook cell that checked it. -->

| ID | Assumption | Category | Reason | Phase | Potential Impact | Validation Status | Owner |
|----|------------|----------|--------|-------|------------------|-------------------|-------|
| A-001 | Delinquency status keeps rising during forbearance, because it is counted from the due date of the last paid instalment | Data | The user guide defines status from the last paid instalment but does not say how forbearance months are reported | 1 | If status is held during forbearance, the forbearance rule reclassifies few loans and matters less | Untested | Taofeek Salami |
| A-002 | The performance data runs at least 24 months past the latest First Payment Date in the 2019 vintage (into 2022), so every loan can complete its window | Data | The user guide text read in Phase 0 does not state the last reporting period | 1 | Loans with incomplete windows would have to be excluded or flagged, shrinking the latest vintage | Untested | Taofeek Salami |
| A-003 | Months before Freddie Mac acquired a loan are not in the data; a loan acquired after its First Payment Date did not default in those unobserved months | Data | Performance records start at acquisition (user guide), while the outcome window starts at First Payment Date | 1 | If some loans were delinquent before acquisition, early defaults are undercounted; Phase 1 counts loans whose first record is later than their First Payment Date | Untested | Taofeek Salami |
| A-004 | Few loans are modified without first reaching 90 or more days delinquent, so not treating a modification as a default changes few outcomes | Data | Under the Default rule a modification is not a default by itself, while Basel treats a distressed restructuring as default; Phase 1 counts modified loans that never reached 90+ before their modification | 1 | If many loans are modified before reaching 90+, the default rate understates distress and a sensitivity check is added in Phase 4 | Untested | Taofeek Salami |
| A-005 | Resolved defaults represent the losses of defaults not yet resolved | Analytical | LGD can only be measured on resolved defaults; slower resolutions, such as foreclosures in long-process states, may lose more | 4 | If unresolved defaults would lose more, LGD and expected loss are understated; Phase 2 counts unresolved defaults by vintage | Untested | Taofeek Salami |

<!-- Category: Business, Data, Analytical or Technical. -->

---

# High-Risk Assumptions

<!-- Assumptions that would change the conclusion or recommendation if wrong. -->

| ID | Reason for High Risk | Mitigation Plan |
|----|----------------------|-----------------|
| A-005 | LGD feeds the expected loss rate that sets the cut-off; if unresolved defaults would lose more, the cut-off is set too low | Unresolved defaults counted by vintage in Phase 2; LGD reported by vintage; the limitation stated beside every expected loss figure |

---

# Validation Status Definitions

| Status | Meaning |
|---------|---------|
| Untested | The assumption has not yet been evaluated. |
| Partially Validated | Some supporting evidence exists, but uncertainty remains. |
| Validated | Evidence supports the assumption within the scope of the project. |
| Rejected | Evidence indicates the assumption was incorrect. |
| No Longer Applicable | The assumption is no longer relevant due to changes in scope or analysis. |
| Not testable | A pre-specified decision or framing that data cannot confirm or reject. Recorded for transparency. |

---

# Review Checklist

Before completing the project, confirm:

- [ ] Every major assumption has been documented.
- [ ] Assumptions are clearly distinguished from observations.
- [ ] Validation status has been updated where applicable.
- [ ] High-risk assumptions have been identified.
- [ ] Business recommendations acknowledge any unresolved assumptions.
