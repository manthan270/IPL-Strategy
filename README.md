# IPL Strategy and Auction Analytics (RCB)

This project analyzes Royal Challengers Bangalore (RCB) across four IPL seasons (2013-2016) to understand why strong batting lineups failed to win a title and to plan player picks for the 2017 Mega Auction.

## Project Files

| File | Description |
| --- | --- |
| [rcb_ipl_solution.sql](rcb_ipl_solution.sql) | MySQL queries answering 15 objective and 11 subjective strategy questions. |
| [RCB-IPL Analysis.docx](RCB-IPL%20Analysis.docx) | Full report with SQL queries, output tables, 29 charts, and insights. |
| [IPL DATA Analysis.pptx](IPL%20DATA%20Analysis.pptx) | 17-slide presentation summarizing the main findings and 2017 auction plan. |

## Dataset

The queries run on a 20-table MySQL `ipl` database covering 4 seasons (2013-2016), 255 matches, and 60,223 ball-by-ball deliveries, including 62 RCB fixtures.

## Key Takeaways

- Batting was not the problem: RCB scored at 8.50 runs per over across 2013-2016, compared to the 7.84 league average.
- Bowling leaked runs in every phase, particularly in the death overs (9.77 vs. 9.57 RPO overall, peaking at 10.21 in 2016).
- Scoring depended heavily on V Kohli, AB de Villiers, and CH Gayle, who scored 66-70% of RCB's runs in 2013, 2015, and 2016. When Gayle had a quiet 2014 season, RCB's win rate fell to 35.71%.
- For the 2017 auction, the numbers point to focusing the budget on death-over bowlers, steady middle-order batters, and genuine all-rounders instead of more top-order power.

## How to Run

The `ipl` database dump is not included in this repository. Once the `ipl` schema is loaded in MySQL 8.0+, run the script from the MySQL CLI or Workbench:

```sql
SOURCE rcb_ipl_solution.sql;
```
