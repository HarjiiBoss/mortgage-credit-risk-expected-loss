# House Style

The visual standard for this project's dashboard and report charts: navy and gold, first set in Project 8 (`fintech-credit-risk-analysis`) and fixed in the playbook after Project 10. `docs/tableau_blueprint.md` and `notebooks/05_report_charts.ipynb` take their colours from this file, so the dashboard and the README charts match.

A project that needs a different value (a client's brand, a severity colour) records the change and its reason under Departures; the rest of the file stays as it is.

---

# Colour Palette

| Name | Hex | RGB | Use |
|------|-----|-----|-----|
| `navy` | `#1F3864` | 31, 56, 100 | KPI cards, panels, bars, titles |
| `gold` | `#D4AF37` | 212, 175, 55 | KPI values, panel headings, the one mark the finding is about |
| `light_grey` | `#D9D9D9` | 217, 217, 217 | Marks that are not the finding, axis lines |
| `text` | `#262626` | 38, 38, 38 | Labels, table text, interval whiskers, zero lines |
| `blue_grey` | `#A9B4C2` | 169, 180, 194 | KPI labels and panel text on navy |
| `background` | `#FFFFFF` | 255, 255, 255 | Dashboard page and report-chart background |
| `card` | `#F5F5F5` | 245, 245, 245 | Dashboard chart cards (Chart Area) |
| `footer_band` | `#DAE3F3` | 218, 227, 243 | Dashboard footer band |

Rules:

1. One gold, `#D4AF37`, for text and marks. Project 8's design record also lists `#C9A84C`; it is not used.
2. Gold marks one thing per chart: the finding the title states. Everything else is light grey or navy.
   A highlight table is the exception: its cells are already shaded from white to navy by value, so it takes no gold. The subtitle (key line) states the finding as a figure from a field and says what the shading means ("darker = more revenue at risk"). An outline drawn over the cells is a floating object that does not stay fixed to them, so it is not used.
3. Gold and light grey are close in lightness (1.49 : 1), so the gold mark is also labelled in text ("meets rules", "highest"). The finding never depends on colour alone.
4. Red is reserved for severity (Chart Integrity). Add it under Departures only when the chart shows a severity.
5. On a chart card, light grey nearly disappears (1.29 : 1 against `card`). Marks that are not the finding are navy there; light grey is kept for a single reference mark (an "all loans" or "before" bar), and that mark carries a value label. Darkening the grey does not help: a darker grey comes closer to gold (`#BFBFBF` against gold is 1.14 : 1).

The notebook reads this table by the names in the first column; keep the names and the hex format when editing a value.

---

# Typography

## Tableau

| Element | Font | Size | Colour |
|---------|------|-----:|--------|
| Dashboard title | Tableau Bold | 16 pt | navy |
| Dashboard subtitle | Tableau Light | 10 pt | text |
| KPI value | Tableau Bold | 28 pt | gold |
| KPI label | Tableau Bold | 11 pt | blue-grey |
| Chart title | Tableau Bold | 10 pt | navy |
| Axis labels | Tableau Light | 8 pt | text |
| Data labels, table text | Tableau Light | 9 pt | text |
| Tooltip, first line | Tableau Bold | 9 pt | navy |
| Tooltip labels | Tableau Light | 9 pt | text |
| Tooltip values | Tableau Bold | 9 pt | navy |
| Panel heading | Tableau Bold | 11 pt | gold |
| Panel text | Tableau Light | 9 pt | blue-grey |
| Panel figures | Tableau Bold | 9 pt | blue-grey |
| Footer | Tableau Light | 8 pt | text, right-aligned |

One font family (Tableau Bold and Tableau Light). No text below 8 pt.

## Report charts (Python)

| Element | Size | Weight | Colour |
|---------|-----:|--------|--------|
| Title (the finding) | 12 pt | Bold | navy, left-aligned |
| Subtitle (what is measured) | 9 pt | Regular | text |
| Axis labels and tick labels | 10 pt | Regular | text |
| Data labels | 9 pt | Regular | text; on a gold bar, navy bold |
| Source line (bottom left) | 8 pt | Regular | text: "Source: <dataset>. <author>." |
| Caveat note (inside the plot, next to the mark it explains) | 8 pt | Italic | text |

Figure size 9 × 4.5 inches, saved at 200 dpi (1800 × 900 pixels). No gridlines; top and right spines off; remaining axis lines light grey. Every chart carries the source line, so a chart shared on its own still names its data. Panels with their own y-scales say "each panel has its own scale" in the subtitle.

---

# Dashboard Canvas and Layout

Fixed size, **1366 × 768 px**. A 1600 × 900 canvas scrolled on a 13-inch laptop screen, where most Tableau Public viewers open a dashboard.

From top to bottom:

1. **Title band:** title and one-line subtitle (data source and period), left-aligned; filters or a parameter control on the right, inside the band, never in a column of their own.
2. **KPI row:** up to four KPI cards of equal width.
3. **Chart area:** the main chart on the left, the supporting chart on the right, each on a chart card.
4. **Commentary row:** a table or third chart on a chart card on the left; the insight panel and the recommendation panel on the right.
5. **Footer:** a `footer_band` strip with source, data notes, project and author, right-aligned.

One dashboard is the default. A second is added only when one page cannot hold the story at this size; the dashboards are then linked by navigation buttons under the title band, the current page's link in gold and the others in `blue_grey`, so a viewer always knows where they are.

## Chart Cards

As in Project 8's dashboard: each chart or table sits on a `card` background, outer padding 4 and inner padding 4, no border. The white gap between cards separates them, so no line is drawn. The chart title (Tableau Bold 10 pt, navy) sits inside the card, top left. Text and navy marks read well on a card (13.88 : 1 and 10.65 : 1); light grey does not (Colour Palette, rule 5).

## Caveat Notes

A caveat that changes how one mark is read (too few cases to trust, a definition, a missing field) is a short note inside that chart, next to the mark: Tableau Light italic 8 pt, text colour. It names the fact and its figures from a field ("120 loans, 5 defaults: too few to show"). Caveats about the whole dashboard go in the footer.

## KPI Cards

- Navy rounded rectangle, 6 pt corner radius, 8–10 pt internal padding, no border.
- Value in gold, label in blue-grey underneath; the value comes from a field, never typed.

## Insight and Recommendation Panels

- Navy background, gold heading, blue-grey text, three bullets at most.
- No typed figures: a figure in a panel comes from a calculated field (Chart Integrity), in Tableau Bold so the reader finds it.

## Chart Treatment

- No gridlines, no borders; remove legends and axes that repeat a label.
- Bar charts start at zero; a diverging bar is centred on zero.
- Intervals are thin text-coloured whiskers, drawn behind the labels, with a white outline so they stay visible where they cross a navy or gold bar (text on navy is 1.3 : 1). Report charts: a 3 pt white stroke under the 1 pt whisker line (matplotlib `path_effects`), on the whisker lines only, not the caps. Tableau: the whisker on a dual axis, a 3 pt white line under a 1 pt text-colour line.

---

# Tooltips

| Setting | Value | Reason |
|---------|-------|--------|
| Show tooltips | On, Responsive | Details on hover without a click |
| Include command buttons | Off | Keep Only and Exclude let a viewer change what the dashboard shows, so the titles no longer match the marks |
| Allow selection by category | Off | Same reason |
| Background | Default white | Navy and text colour both meet the contrast ratio on white |

The first line names the mark (Tableau Bold, navy). On each line under it, the label is Tableau Light in text colour and the value is Tableau Bold in navy, as in Project 8 and Tableau's default tooltip: the value is what a viewer hovers for. Fields shown in a tooltip must be on that sheet's marks card. KPI and text sheets have tooltips off.

---

# Accessibility

| Pair | Contrast | Use |
|------|---------:|-----|
| Gold on navy | 5.52 : 1 | KPI values, panel headings |
| Blue-grey on navy | 5.53 : 1 | KPI labels, panel text |
| Navy on white | 11.62 : 1 | Titles |
| Text on gold | 7.2 : 1 | Label on a gold bar |
| Navy on gold | 5.52 : 1 | Bold label on a gold bar |
| Gold against light grey | 1.49 : 1 | Too close to rely on; label the gold mark in text |
| Text on card | 13.88 : 1 | Chart titles, labels and notes on a chart card |
| Navy on card | 10.65 : 1 | Marks that are not the finding, on a chart card |
| Light grey on card | 1.29 : 1 | Too faint: navy instead (Colour Palette, rule 5) |
| Text on footer band | 11.72 : 1 | Footer |
| Text on navy | 1.30 : 1 | Whiskers on navy bars need the white outline |

All text meets the WCAG AA ratio of 4.5 : 1.

---

# Departures

| What | House style | This project | Reason |
|------|-------------|--------------|--------|
| Dashboard panel text and figures | Tableau Light / Bold 9 pt, blue-grey | 10 pt | A dashboard review found the 9 pt light panel text hard to read at presentation size; the three bullets fit at 10 pt in the space the panels already have |
| Whisker outline in report charts | White outline on the whisker lines only, not the caps | White outline on the caps as well as the lines | Chosen after comparing both renders in Phase 5: with the caps outlined, a cap inside a navy bar stays visible; the cost is a small white notch where it meets the line |
