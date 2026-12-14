# Tableau Dashboard Blueprint

The plan for the Tableau Public dashboard, agreed before it is built. The house style (`docs/house_style.md`, Playbook v3.17.0) sets the palette, typography, canvas, chart cards, caveat notes, KPI cards, panels, chart treatment and tooltips; this file records what this dashboard shows and anything it adds.

---

# Dashboard Overview

| Field | Value |
|--------|-------|
| Dashboard Name | DB01 - Cut-off Options and Expected Loss |
| Workbook | `tableau/mortgage_credit_risk_dashboard.twbx` |
| Business Question | Which loans, described only by what is known at origination, carry an expected loss high enough that a mortgage credit policy should decline them or refer them for manual review at a cut-off? |
| Audience | Credit policy committee (primary); credit risk analysts and model reviewers (secondary) |
| Scope | Out-of-time loans, originated 2017 Q3–Q4; one control, the LGD scenario |
| Published | |
| Last Updated | 2026-12-14 |

---

# Dashboard Objective

Show, on one screen, that the application score ranks and estimates default risk on loans it was not built on, what each cut-off option does to the accepted default rate, and how far expected loss moves between the base-case and crisis loss severity, so the committee can choose a cut-off and the loss severity to price at.

---

# Target Audience

- Executive: the credit policy committee, which chooses the cut-off option and the loss severity used in pricing.
- Technical Analyst: credit risk analysts and model reviewers, who check the score's validation before it is used.

---

# Primary KPIs

Every value comes from a field in the source table; none is typed.

| KPI | Definition | Business Purpose | Source |
|-----|------------|------------------|--------|
| Out-of-time AUC | Area under the ROC curve of the application score on out-of-time loans, with its 95% bootstrap interval in the label | Whether the score ranks default risk on later loans it was not built on (threshold 0.70, fixed in Phase 3) | `outputs/p4_discrimination.csv` → `auc`, `auc_ci_low`, `auc_ci_high` (out-of-time row) |
| Accepted default rate, option 1 | 24-month default rate among loans accepted when the riskiest band is declined and the next referred; the label gives the rate for all out-of-time loans | The effect of the least restrictive cut-off option on the accepted book | `outputs/p5_dashboard_options.csv` → `default_rate_pct` (option 1 and all-loans rows) |
| Expected loss | Expected loss as a percentage of original balance for all out-of-time loans, at the LGD the parameter selects (base case or crisis) | How much the level of expected loss depends on the loss severity assumed | `outputs/p4_downturn_el.csv` → `el_rate_base_pct` or `el_rate_downturn_pct` (row `all`) |

---

# Planned Visualizations

Sheet names are `NN - Type - Name`: KPIs first, then charts, then text sheets. The dashboard has no table.

| Worksheet | Visualization | Business Question Answered | Source |
|-----------|---------------|----------------------------|--------|
| 01 - KPI - Out-of-time AUC | KPI card | Does the score rank risk on later loans? | `p4_discrimination.csv` |
| 02 - KPI - Accepted Default Rate | KPI card | What does the first cut-off option do to the accepted book? | `p5_dashboard_options.csv` |
| 03 - KPI - Expected Loss | KPI card, value and label follow the LGD parameter | How large is expected loss at the selected severity? | `p4_downturn_el.csv` |
| 04 - Chart - Calibration by Risk Band | Dot plot (deviation), risk bands 1–10: observed rate as a navy dot with its 95% Wilson whisker, predicted rate as a gold dash; same design as `chart_01`. Title: "Predicted default rate fell within the observed 95% interval in [bands inside] of 10 risk bands" | Are the score's predicted default rates right, band by band? | `p4_calibration.csv` (out-of-time rows), `p4_calibration_summary.csv` |
| 05 - Chart - Cut-off Options | Horizontal bars from zero (magnitude) with 95% Wilson whiskers: All loans in light grey with its value label (the single reference mark), options 1–3 navy, none gold; same design as `chart_02`. Title: "Each extra band declined lowers the accepted default rate, from [all loans] to [option 3]" | What does each cut-off option do to the accepted default rate, and at what share declined and referred? | `p5_dashboard_options.csv` |
| 06 - Chart - Expected Loss by Risk Band | Vertical bars from zero (magnitude), band 1 gold, bands 2–10 navy, at the LGD the parameter selects. Title: "At [scenario] LGD, the riskiest band's expected loss is [band 1 rate] of original balance" | Where does expected loss sit, and how much does it move with loss severity? | `p4_downturn_el.csv` (bands 1–10) |
| 07a - Text - Insight 1 to 07c - Text - Insight 3 | Three text worksheets, one bullet each, each built from calculated fields in one source table, stacked in the insight panel | What does the data say? | `p4_discrimination.csv`, `p5_dashboard_options.csv`, `p4_downturn_el.csv` |

The recommendation panel holds actions and no figures. Any figure in either panel comes from a calculated field, never from typed text (Chart Integrity).

## Panel wording (from the executive summary)

**Insight.** Every figure comes from a calculated field:

1. On [loans] out-of-time loans the score's AUC was [AUC] (95% interval [low]–[high]), passing the threshold fixed before it was built.
2. Declining the riskiest band and referring the next leaves an accepted default rate of [option 1 rate], against [all loans rate] for all loans.
3. At crisis loss severity, expected loss is [ratio] times the base case: [base rate] to [crisis rate] of original balance.

**Recommendation.** Actions only:

1. Choose one of the three cut-off options, sizing the refer band against underwriting capacity.
2. Price with expected loss at both loss severities until more 2016–2019 defaults have resolved.
3. Each quarter, monitor the score's population stability and back-test observed against predicted default rates by risk band.

---

# Filters

None. One parameter, **LGD scenario** (string list: Base case, Crisis; default Base case), shown as a single-value control in the title band. It drives 03, 06 and the 06 caveat note. It does not change 01, 02, 04, 05 or the panels: Insight bullet 3 states both levels, so its text holds at either setting.

---

# Dashboard Layout

Fixed size, 1366 × 768 px (`docs/house_style.md` → Dashboard Canvas and Layout), tiled containers renamed `VC - Main`, then one `HC - <Row>` per row.

```text
+--------------------------------------------------------------------------+
| Mortgage Credit Risk & Expected Loss               LGD scenario [Base v] |
| Application score and cut-off options · Freddie Mac out-of-time loans    |
+------------------------+------------------------+------------------------+
| 0.809                  | 0.226%                 | 0.0135%                |
| Out-of-time AUC        | Accepted default rate, | Expected loss, % of    |
| (95% 0.774–0.841)      | option 1 (all 0.552%)  | balance, base-case LGD |
+------------------------+-----+------------------+------------------------+
| 04 Calibration by risk band  | 05 Cut-off options                        |
| (dot plot: navy dots,        | (bars: All loans light grey, options 1-3  |
|  gold dashes)   [card]       |  navy, no gold)                   [card]  |
+------------------------------+-----------------+-------------------------+
| 06 Expected loss by band     | Insight         | Recommendation          |
| (band 1 gold; caveat note)   | (3 bullets)     | (3 bullets)             |
|                 [card]       |                 |                         |
+------------------------------+-----------------+-------------------------+
| Source: Freddie Mac Single-Family Loan-Level Dataset · out-of-time loans |
| 2017 Q3–Q4 · Taofeek Salami                            (footer_band)     |
+--------------------------------------------------------------------------+
```

The figures in the sketch show where values go; on the dashboard each comes from a field.

---

# User Interactions

- Filters: none.
- Parameter: LGD scenario, in the title band (see Filters).
- Highlight actions: none.
- Drill-down: none.
- Tooltips: 04 shows band, loans, defaults, observed rate with its interval and the predicted rate; 05 shows the option, share declined, share referred, accepted default rate and its interval; 06 shows band and expected loss at the selected LGD. KPI and text sheets have no tooltip.
- Navigation buttons: none (one dashboard).
- Caveat notes, inside the chart next to the mark (Tableau Light italic 8 pt, text colour):
  - 05, beside the option 1 and option 2 bars: "Option 1's and option 2's intervals overlap."
  - 06, when the parameter is Base case: "Base-case LGD counts paid-off defaults as zero loss ([based on])", the bracket from `p4_lgd_ead.csv` → `based_on` ("172 resolved training defaults (140 paid off, 32 credit events)").
  - 06, when the parameter is Crisis: "Crisis LGD: the loss severity of resolved 2006–2008 defaults."

Tooltip settings on every sheet with a tooltip (04, 05, 06; `docs/house_style.md` → Tooltips): Show tooltips on, Responsive; Include command buttons off; Allow selection by category off. Keep Only and Exclude would let a viewer change what the dashboard shows, so the titles would no longer match the marks.

---

# Design Notes

House style throughout. The one departure in `docs/house_style.md` (whisker caps outlined) applies to the report charts; the dashboard whiskers follow the house style's Tableau method.

## Colour Palette

- Chart cards `card` (`#F5F5F5`) behind 04, 05 and 06; marks that are not the finding are navy on a card (rule 5).
- Gold marks the one thing each title is about: the predicted rate in 04 (the dashes, as in `chart_01`) and band 1 in 06. 05 has no gold mark: its title states the fall across all three options, and the committee chooses among them.
- Light grey is used once, for the All loans bar in 05: the single reference mark, carrying its value label.
- Footer band `footer_band` (`#DAE3F3`).

---

## Typography

House style.

---

## Accessibility

House style contrast ratios apply. The gold band 1 bar in 06 carries its value label in bold navy (5.52 : 1 on gold); the gold dashes in 04 are named in the legend line under the title ("navy dot: observed, with 95% interval · gold dash: predicted"), so no finding depends on colour alone. Whiskers in 04 and 05 have the white outline (Chart Treatment).

---

## Layout Notes

Three equal KPI cards. The chart row splits 50 / 50; the commentary row puts 06 under 04 at the same width and the two panels under 05. No floating objects: the parameter control sits in the title band's horizontal container.

---

# Validation Checklist

- [ ] KPIs verified against source data
- [ ] Calculated fields validated
- [ ] Filters tested (none: confirm none is shown)
- [ ] Parameters tested (LGD scenario: 03, 06 and the 06 caveat change; nothing else does)
- [ ] Tooltips reviewed
- [ ] Checked on Tableau Public after publishing (fonts draw larger there; no text cut off or shown as #####)
- [ ] Titles and annotations completed
- [ ] Dashboard answers the intended business question
- [ ] Performance acceptable
- [ ] Ready for publication

---

# Business Commentary

The dashboard shows that the score passed its out-of-time test, that each extra band declined lowers the accepted default rate at the cost of more lending declined, and that the level of expected loss, though not the ranking of bands, depends on the loss severity assumed. It supports choosing one of the three cut-off options with its cost in view and pricing at both severities.

---

# Future Improvements

- Add margin and cost data so the cut-off options can show expected profit as well as expected loss.
- A second page with the vintage curves and the default rate by credit-score band, if the committee asks for the background.

---

# Notes

The workbook connects only to aggregated tables in `outputs/`; no loan-level row or loan-level score is published.
