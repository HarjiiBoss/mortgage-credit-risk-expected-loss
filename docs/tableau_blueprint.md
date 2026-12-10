# Tableau Dashboard Blueprint

<!-- Plan the dashboard before building it. Every visual should support a business decision. -->

---

# Dashboard Overview

| Field | Value |
|--------|-------|
| Dashboard Name | To be defined in Phase 5 |
| Business Question | To be defined in Phase 0 |
| Audience | To be defined in Phase 5 |
| Last Updated | 2026-12-10 |

---

# Dashboard Objective

Describe the primary decision this dashboard is intended to support.

---

# Target Audience

- Executive
- Business Manager
- Operations Team
- Technical Analyst
- Other:

---

# Primary KPIs

| KPI | Definition | Business Purpose |
|-----|------------|------------------|
| | | |

---

# Planned Visualizations

Sheet names are `NN - Type - Name`, numbered KPIs first, then charts, then tables, then text sheets, so every chart is numbered before any table.

| Worksheet | Visualization | Business Question Answered |
|-----------|---------------|----------------------------|
| | | |

---

# Filters

- Date
- Region
- Product
- Customer Segment
- Other:

---

# Dashboard Layout

Fixed size, 1366 × 768 px (`docs/house_style.md` → Dashboard Canvas and Layout), built from tiled containers, each renamed (`VC - Main`, then one `HC - <Row>` per row). Sketch the layout below.

```text
+----------------------------------------------------------+
| Title                                          [Filters] |
| Subtitle: data source and period                         |
+--------------+--------------+--------------+-------------+
| KPI card     | KPI card     | KPI card     | KPI card    |
+--------------+--------------+--------------+-------------+
| Main chart                  | Supporting chart           |
+-----------------------------+--------------+-------------+
| Table or third chart        | Insight      | Recommend-  |
|                             | panel        | ation panel |
+-----------------------------+--------------+-------------+
|           Footer: source, data notes, project and author |
+----------------------------------------------------------+
```

---

# User Interactions

- Filters
- Highlight actions
- Drill-down
- Tooltips: what each sheet's tooltip shows
- Navigation buttons

Tooltip settings on every sheet (`docs/house_style.md` → Tooltips): Show tooltips on, Responsive; Include command buttons off; Allow selection by category off. Keep Only and Exclude would let a viewer change what the dashboard shows, so the titles would no longer match the marks.

---

# Design Notes

The house style in `docs/house_style.md` sets the palette, typography (tooltips included), canvas, KPI cards, panels and chart treatment. Record here only what this dashboard adds or changes, and the reason; add a departure to the house style's Departures section too.

## Colour Palette

Which palette colour each element uses (for example, which mark is gold and why).

---

## Typography

House style. Record any change and its reason.

---

## Accessibility

House style contrast ratios apply. Record how the gold mark is labelled in text, and any pair this dashboard adds.

---

## Layout Notes

Record any layout or spacing decisions, and each floating object with the reason it cannot be tiled.

---

# Validation Checklist

- [ ] KPIs verified against source data
- [ ] Calculated fields validated
- [ ] Filters tested
- [ ] Parameters tested
- [ ] Tooltips reviewed
- [ ] Checked on Tableau Public after publishing (fonts draw larger there; no text cut off or shown as #####)
- [ ] Titles and annotations completed
- [ ] Dashboard answers the intended business question
- [ ] Performance acceptable
- [ ] Ready for publication

---

# Business Commentary

Summarize the intended business insights and decisions this dashboard should support.

---

# Future Improvements

Record ideas for future dashboard enhancements.

-

-

-

---

# Notes

Record implementation notes, design decisions, or other information that does not belong elsewhere.
