# IPL Strategy and Auction Analytics (RCB)

A SQL and business analysis project examining Royal Challengers Bangalore (RCB) across four IPL seasons (2013-2016). The goal is to find out why RCB's strong batting lineups failed to win a title and use those findings to shape a squad plan for the 2017 Mega Auction.

## Files in This Repository

| File | What it contains |
| --- | --- |
| [rcb_ipl_solution.sql](rcb_ipl_solution.sql) | MySQL script answering 15 objective and 11 subjective strategy questions. |
| [RCB-IPL Analysis.docx](RCB-IPL%20Analysis.docx) | Complete report with SQL queries, query outputs, 29 charts, and written insights. |
| [IPL DATA Analysis.pptx](IPL%20DATA%20Analysis.pptx) | 17-slide presentation summarizing the main findings and 2017 auction plan. |

## Dataset

The analysis uses a 20-table MySQL `ipl` database covering 4 seasons (2013-2016), 255 league matches, and 60,223 ball-by-ball deliveries, including 62 RCB fixtures. (The database dump is not included in this repository.)

## Key Findings

- **Batting was not the problem:** RCB scored at 8.50 runs per over compared to the 7.84 league average.
- **Bowling leaked runs in every phase:** RCB's economy was worse than the league average in powerplay, middle, and death overs (9.77 vs. 9.57 RPO at the death, peaking at 10.21 in 2016).
- **Heavy reliance on three batters:** V Kohli, AB de Villiers, and CH Gayle accounted for 66-70% of RCB's runs in 2013, 2015, and 2016. When Gayle dipped in 2014, RCB's win rate fell to 35.71%.
- **2017 auction direction:** Shift budget away from top-order firepower toward death-over bowlers, consistent Indian middle-order batters, and dual-skill all-rounders, paired with venue-specific toss decisions.

## Running the SQL Script

Load the `ipl` schema into MySQL 8.0+ and run:

```sql
SOURCE rcb_ipl_solution.sql;
```
