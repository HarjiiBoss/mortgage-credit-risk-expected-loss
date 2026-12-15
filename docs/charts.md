# Chart Register

<!-- One row for every chart kept in the project (Playbook Part IV → Chart Selection):
     - every image saved to outputs/ or reports/;
     - every worksheet in a Tableau workbook, written as  tableau/<workbook> > <worksheet name>.
     Relationship: deviation, correlation, ranking, distribution, change over time, magnitude,
     part-to-whole, spatial, flow, or Table/KPI for a text table or KPI card.
     Chart type: one listed for that relationship in Chart Selection, or give the reason in Note.
     Title: the finding, not the measure ("Defaults doubled after June", not "Default trend").
     tools/check_charts.py checks this file. Exploratory plots that are not saved need no row.
     Delete this comment before the repository goes public. -->

| File | Relationship | Chart type | Title | Note |
|---|---|---|---|---|
| outputs/chart_01_predicted_vs_observed_by_band.png | Deviation | Dot plot | Predicted default rate fell within the observed 95% interval in all 10 risk bands | Out-of-time risk bands 1–10; navy dot: observed rate with its 95% Wilson interval; gold dash: predicted rate (mean PD of the band) |
| outputs/chart_02_accepted_default_rate_by_option.png | Magnitude | Bar | Each extra band declined lowers the accepted default rate, from 0.552% to 0.112% | Out-of-time loans; each option's label names the bands declined, referred and accepted, with loan counts; referred loans are not counted as accepted; horizontal bars from zero with 95% Wilson intervals, all loans included as the light-grey reference bar; options in navy, none gold (the title states the fall across all three); option 1's and option 2's intervals overlap; whiskers outlined in white |
| outputs/chart_03_expected_loss_base_vs_crisis.png | Magnitude | Bar | At crisis loss severity, expected loss is 14.8 times the base case | Out-of-time risk bands; two panels with their own scales (base-case LGD, crisis LGD); vertical bars from zero; band 1 gold in both |
| outputs/chart_04_vintage_curves.png | Change over time | Line | 2007 loans hit 4.47% by month 24; 2016–2019 loans stayed at 0.50–0.63% | Cumulative default rate by month since first payment, all vintages; forbearance and disaster months not counted toward 90 days; 2016–2019 labelled as one group |
| outputs/chart_05_default_rate_by_credit_score.png | Magnitude | Bar | In both eras the default rate falls at every credit-score step: 12.77% to 0.57% (2006–2008), 2.09% to 0.18% from 620 up (2018–2019) | Two panels with their own scales; vertical bars from zero with 95% Wilson intervals, whiskers outlined in white; a band under the minimum segment size is left out and noted in its slot (2018–2019 below 620: 120 loans, 5 defaults) |
