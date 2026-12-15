/* =====================================================================
   RCB IPL STRATEGY — STUDENT ANSWER TEMPLATE
   ===================================================================== */

USE ipl;


/* =====================================================================
   OBJECTIVE QUESTIONS
   ===================================================================== */

-- O1.
-- List the different dtypes of columns in table "ball_by_ball" (using
-- information schema)
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE,
    COLUMN_KEY
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND table_name = 'Ball_by_Ball'
ORDER BY ORDINAL_POSITION;


-- O2.
-- What is the total number of runs scored in 1st season by RCB (bonus: also
-- include the extra runs using the extra runs table)
WITH rcb_s1_matches AS (
    SELECT
        m.Match_Id,
        t.Team_Id AS rcb_id
    FROM Matches m
    JOIN Team t
        ON t.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Season_Id = (SELECT MIN(Season_Id) FROM Matches)
      AND (m.Team_1 = t.Team_Id OR m.Team_2 = t.Team_Id)
)
SELECT
    SUM(COALESCE(b.Runs_Scored, 0)) AS bat_runs,
    SUM(COALESCE(er.Extra_Runs, 0)) AS extra_runs,
    SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) AS total_with_extras
FROM rcb_s1_matches rm
JOIN Ball_by_Ball b
    ON b.Match_Id = rm.Match_Id
   AND b.Team_Batting = rm.rcb_id
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No;


-- O3.
-- How many players were more than the age of 25 during season 2014?
SELECT
    COUNT(*) AS players_over_25_in_2014
FROM (
    SELECT
        pm.Player_Id,
        MAX(m.Match_Date) AS last_match_date
    FROM Matches m
    JOIN Season s
        ON m.Season_Id = s.Season_Id
    JOIN Player_Match pm
        ON m.Match_Id = pm.Match_Id
    WHERE s.Season_Year = 2014
    GROUP BY pm.Player_Id
) sp
JOIN Player p
    ON sp.Player_Id = p.Player_Id
WHERE p.DOB IS NOT NULL
  AND TIMESTAMPDIFF(YEAR, p.DOB, sp.last_match_date) > 25;


-- O4.
-- How many matches did RCB win in 2013?
SELECT
    COUNT(*) AS rcb_wins_2013
FROM Matches m
JOIN Team t
    ON m.Match_Winner = t.Team_Id
JOIN Season s
    ON m.Season_Id = s.Season_Id
WHERE t.Team_Name = 'Royal Challengers Bangalore'
  AND s.Season_Year = 2013;


-- O5.
-- List the top 10 players according to their strike rate in the last 4
-- seasons
WITH last_4_seasons AS (
    SELECT DISTINCT
        s.Season_Id,
        s.Season_Year
    FROM Matches m
    JOIN Season s
        ON m.Season_Id = s.Season_Id
    ORDER BY s.Season_Year DESC
    LIMIT 4
),
top_strikers AS (
    SELECT
        b.Striker AS Player_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS runs,
        COUNT(*) AS balls_faced,
        ROUND(SUM(COALESCE(b.Runs_Scored, 0)) * 100.0 / COUNT(*), 2) AS strike_rate
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    JOIN last_4_seasons l4
        ON m.Season_Id = l4.Season_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
       AND er.Extra_Type_Id = 2
    WHERE er.Match_Id IS NULL
    GROUP BY b.Striker
    HAVING COUNT(*) >= 100
    ORDER BY strike_rate DESC, runs DESC
    LIMIT 10
)
SELECT
    p.Player_Name,
    ts.runs,
    ts.balls_faced,
    ts.strike_rate
FROM top_strikers ts
JOIN Player p
    ON ts.Player_Id = p.Player_Id
ORDER BY ts.strike_rate DESC, ts.runs DESC;


-- O6.
-- What are the average runs scored by each batsman considering all the
-- seasons?
SELECT
    p.Player_Name,
    bt.total_runs,
    bt.matches,
    ROUND(bt.total_runs * 1.0 / bt.matches, 2) AS avg_runs_per_match
FROM (
    SELECT
        Striker AS Player_Id,
        SUM(COALESCE(Runs_Scored, 0)) AS total_runs,
        COUNT(DISTINCT Match_Id) AS matches
    FROM Ball_by_Ball
    GROUP BY Striker
) bt
JOIN Player p
    ON bt.Player_Id = p.Player_Id
ORDER BY avg_runs_per_match DESC, bt.total_runs DESC, p.Player_Name;


-- O7.
-- What are the average wickets taken by each bowler considering all the
-- seasons?
SELECT
    p.Player_Name,
    bs.total_wickets,
    bs.matches,
    ROUND(bs.total_wickets * 1.0 / bs.matches, 2) AS avg_wickets_per_match
FROM (
    SELECT
        b.Bowler AS Player_Id,
        COUNT(wt.Player_Out) AS total_wickets,
        COUNT(DISTINCT b.Match_Id) AS matches
    FROM Ball_by_Ball b
    LEFT JOIN Wicket_Taken wt
        ON b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
    HAVING COUNT(wt.Player_Out) >= 1
) bs
JOIN Player p
    ON bs.Player_Id = p.Player_Id
ORDER BY avg_wickets_per_match DESC, bs.total_wickets DESC, p.Player_Name;


-- O8.
-- List all the players who have average runs scored greater than the overall
-- average and who have taken wickets greater than the overall average
WITH batsman_avg AS (
    SELECT
        Striker AS player_id,
        SUM(COALESCE(Runs_Scored, 0)) * 1.0 / COUNT(DISTINCT Match_Id) AS avg_runs
    FROM Ball_by_Ball
    GROUP BY Striker
),
bowler_avg AS (
    SELECT
        b.Bowler AS player_id,
        COUNT(wt.Player_Out) * 1.0 / COUNT(DISTINCT b.Match_Id) AS avg_wkts
    FROM Ball_by_Ball b
    LEFT JOIN Wicket_Taken wt
        ON b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
),
overall_benchmarks AS (
    SELECT
        (SELECT AVG(avg_runs) FROM batsman_avg) AS overall_avg_runs,
        (SELECT AVG(avg_wkts) FROM bowler_avg) AS overall_avg_wkts
)
SELECT
    p.Player_Name,
    ROUND(ba.avg_runs, 2) AS avg_runs,
    ROUND(bo.avg_wkts, 2) AS avg_wkts
FROM batsman_avg ba
JOIN bowler_avg bo
    ON ba.player_id = bo.player_id
JOIN overall_benchmarks ob
    ON ba.avg_runs > ob.overall_avg_runs
   AND bo.avg_wkts > ob.overall_avg_wkts
JOIN Player p
    ON ba.player_id = p.Player_Id
ORDER BY ba.avg_runs DESC, bo.avg_wkts DESC;


-- O9.
-- Create a table rcb_record table that shows the wins and losses of RCB in an
-- individual venue.
DROP TABLE IF EXISTS rcb_record;
CREATE TABLE rcb_record AS
SELECT
    v.Venue_Id,
    v.Venue_Name,
    rvs.wins,
    rvs.losses
FROM (
    SELECT
        m.Venue_Id,
        SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) AS wins,
        SUM(CASE WHEN m.Match_Winner IS NOT NULL AND m.Match_Winner <> rcb.Team_Id THEN 1 ELSE 0 END) AS losses
    FROM Matches m
    JOIN Team rcb
        ON rcb.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Team_1 = rcb.Team_Id
       OR m.Team_2 = rcb.Team_Id
    GROUP BY m.Venue_Id
) rvs
JOIN Venue v
    ON rvs.Venue_Id = v.Venue_Id;

SELECT
    Venue_Id,
    Venue_Name,
    wins,
    losses
FROM rcb_record
ORDER BY wins DESC, losses ASC, Venue_Name;


-- O10.
-- What is the impact of bowling style on wickets taken?
SELECT
    bs.Bowling_skill AS bowling_style,
    SUM(bw.wkts) AS total_wickets,
    COUNT(*) AS num_bowlers,
    ROUND(SUM(bw.wkts) * 1.0 / COUNT(*), 2) AS wickets_per_bowler
FROM (
    SELECT
        b.Bowler AS Player_Id,
        COUNT(*) AS wkts
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball b
        ON wt.Match_Id = b.Match_Id
       AND wt.Over_Id = b.Over_Id
       AND wt.Ball_Id = b.Ball_Id
       AND wt.Innings_No = b.Innings_No
    WHERE wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY b.Bowler
) bw
JOIN Player p
    ON bw.Player_Id = p.Player_Id
JOIN Bowling_Style bs
    ON p.Bowling_skill = bs.Bowling_Id
GROUP BY bs.Bowling_Id, bs.Bowling_skill
ORDER BY total_wickets DESC;


-- O11.
-- Write the SQL query to provide a status of whether the performance of the
-- team is better than the previous year's performance on the basis of the
-- number of runs scored by the team in the season and the number of
-- wickets taken
WITH rcb_matches AS (
    SELECT
        m.Match_Id,
        s.Season_Year,
        t.Team_Id AS rcb_id
    FROM Matches m
    JOIN Season s
        ON m.Season_Id = s.Season_Id
    JOIN Team t
        ON t.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Team_1 = t.Team_Id
       OR m.Team_2 = t.Team_Id
),
rcb_season AS (
    SELECT
        rm.Season_Year,
        SUM(CASE WHEN b.Team_Batting = rm.rcb_id
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) AS runs,
        COUNT(wt.Player_Out) AS wkts
    FROM rcb_matches rm
    JOIN Ball_by_Ball b
        ON rm.Match_Id = b.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Team_Batting = rm.rcb_id
       AND b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    LEFT JOIN Wicket_Taken wt
        ON b.Team_Bowling = rm.rcb_id
       AND b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY rm.Season_Year
),
rcb_yoy AS (
    SELECT
        Season_Year,
        runs,
        wkts,
        LAG(runs) OVER (ORDER BY Season_Year) AS prev_runs,
        LAG(wkts) OVER (ORDER BY Season_Year) AS prev_wkts
    FROM rcb_season
)
SELECT
    Season_Year,
    runs,
    wkts,
    runs - prev_runs AS runs_vs_prev,
    wkts - prev_wkts AS wkts_vs_prev,
    CASE
        WHEN prev_runs IS NULL THEN 'Baseline (First Season)'
        WHEN runs > prev_runs AND wkts > prev_wkts THEN 'Better than previous year'
        WHEN runs < prev_runs AND wkts < prev_wkts THEN 'Worse than previous year'
        ELSE 'Mixed (not strictly better on both metrics)'
    END AS performance_status
FROM rcb_yoy
ORDER BY Season_Year;


-- O12.
-- Can you derive more KPIs for the team strategy?
-- KPI A: RCB win % by season
SELECT
    s.Season_Year,
    COUNT(*) AS played,
    SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) AS wins,
    ROUND(SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS win_pct
FROM Matches m
JOIN Season s
    ON m.Season_Id = s.Season_Id
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
WHERE m.Team_1 = rcb.Team_Id
   OR m.Team_2 = rcb.Team_Id
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- KPI B: Boundary reliance — % of RCB runs from 4s and 6s
WITH rcb_matches AS (
    SELECT
        m.Match_Id,
        rcb.Team_Id AS rcb_id
    FROM Matches m
    JOIN Team rcb
        ON rcb.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Team_1 = rcb.Team_Id
       OR m.Team_2 = rcb.Team_Id
)
SELECT
    ROUND(
        SUM(CASE WHEN b.Runs_Scored IN (4, 6) THEN b.Runs_Scored ELSE 0 END) * 100.0
        / NULLIF(SUM(COALESCE(b.Runs_Scored, 0)), 0),
        2
    ) AS pct_runs_from_boundaries
FROM rcb_matches rm
JOIN Ball_by_Ball b
    ON b.Match_Id = rm.Match_Id
   AND b.Team_Batting = rm.rcb_id;

-- KPI C: Top 5 RCB run-scorers
WITH rcb_matches AS (
    SELECT
        m.Match_Id,
        rcb.Team_Id AS rcb_id
    FROM Matches m
    JOIN Team rcb
        ON rcb.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Team_1 = rcb.Team_Id
       OR m.Team_2 = rcb.Team_Id
),
top_scorers AS (
    SELECT
        b.Striker AS Player_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS runs
    FROM rcb_matches rm
    JOIN Ball_by_Ball b
        ON b.Match_Id = rm.Match_Id
       AND b.Team_Batting = rm.rcb_id
    GROUP BY b.Striker
    ORDER BY runs DESC
    LIMIT 5
)
SELECT
    p.Player_Name,
    ts.runs
FROM top_scorers ts
JOIN Player p
    ON ts.Player_Id = p.Player_Id
ORDER BY ts.runs DESC;

-- Bonus KPI 1: Powerplay Run Rate (Overs 1–6) — RCB vs League
SELECT
    s.Season_Year,
    ROUND(
        SUM(CASE WHEN b.Team_Batting = rcb.Team_Id
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) * 6.0
        / NULLIF(SUM(CASE WHEN b.Team_Batting = rcb.Team_Id THEN 1 ELSE 0 END), 0),
        2
    ) AS rcb_powerplay_rr,
    ROUND(
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) * 6.0 / COUNT(*),
        2
    ) AS league_powerplay_rr
FROM Ball_by_Ball b
JOIN Matches m
    ON b.Match_Id = m.Match_Id
JOIN Season s
    ON m.Season_Id = s.Season_Id
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No
WHERE b.Innings_No IN (1, 2)
  AND b.Over_Id BETWEEN 1 AND 6
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- Bonus KPI 2: Death Overs Economy (Overs 16–20) — RCB vs League
SELECT
    s.Season_Year,
    ROUND(
        SUM(CASE WHEN b.Team_Bowling = rcb.Team_Id
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) * 6.0
        / NULLIF(SUM(CASE WHEN b.Team_Bowling = rcb.Team_Id THEN 1 ELSE 0 END), 0),
        2
    ) AS rcb_death_economy,
    ROUND(
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) * 6.0 / COUNT(*),
        2
    ) AS league_death_economy
FROM Ball_by_Ball b
JOIN Matches m
    ON b.Match_Id = m.Match_Id
JOIN Season s
    ON m.Season_Id = s.Season_Id
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No
WHERE b.Innings_No IN (1, 2)
  AND b.Over_Id BETWEEN 16 AND 20
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- Bonus KPI 3: Toss Win Conversion Rate Across All Teams
SELECT
    t.Team_Name,
    COUNT(*) AS tosses_won,
    SUM(CASE WHEN m.Match_Winner = m.Toss_Winner THEN 1 ELSE 0 END) AS matches_won_after_toss,
    ROUND(
        SUM(CASE WHEN m.Match_Winner = m.Toss_Winner THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS toss_win_conversion_pct
FROM Matches m
JOIN Team t
    ON m.Toss_Winner = t.Team_Id
WHERE m.Match_Winner IS NOT NULL
GROUP BY t.Team_Id, t.Team_Name
ORDER BY toss_win_conversion_pct DESC;

-- Bonus KPI 4: Home vs Away Win Ratio for RCB
SELECT
    CASE
        WHEN v.Venue_Name = 'M Chinnaswamy Stadium' THEN 'Home'
        ELSE 'Away'
    END AS match_location,
    COUNT(*) AS matches_played,
    SUM(CASE WHEN m.Match_Winner IS NOT NULL THEN 1 ELSE 0 END) AS completed_matches,
    SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) AS wins,
    ROUND(SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS win_pct_all_matches,
    ROUND(
        SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) * 100.0
        / NULLIF(SUM(CASE WHEN m.Match_Winner IS NOT NULL THEN 1 ELSE 0 END), 0),
        2
    ) AS win_pct_completed
FROM Matches m
JOIN Venue v
    ON m.Venue_Id = v.Venue_Id
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
WHERE m.Team_1 = rcb.Team_Id
   OR m.Team_2 = rcb.Team_Id
GROUP BY match_location;


-- O13.
-- Using SQL, write a query to find out the average wickets taken by each
-- bowler in each venue. Also, rank bowlers within each venue based on their
-- average wickets.
WITH bowler_venue AS (
    SELECT
        m.Venue_Id,
        b.Bowler AS Player_Id,
        COUNT(wt.Player_Out) AS wickets,
        ROUND(COUNT(wt.Player_Out) * 1.0 / COUNT(DISTINCT b.Match_Id), 2) AS avg_wickets
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Wicket_Taken wt
        ON b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY m.Venue_Id, b.Bowler
    HAVING COUNT(wt.Player_Out) >= 1
),
ranked_venue AS (
    SELECT
        Venue_Id,
        Player_Id,
        wickets,
        avg_wickets,
        DENSE_RANK() OVER (
            PARTITION BY Venue_Id
            ORDER BY avg_wickets DESC, wickets DESC
        ) AS venue_rank
    FROM bowler_venue
)
SELECT
    v.Venue_Name,
    p.Player_Name,
    rv.wickets,
    rv.avg_wickets,
    rv.venue_rank
FROM ranked_venue rv
JOIN Venue v
    ON rv.Venue_Id = v.Venue_Id
JOIN Player p
    ON rv.Player_Id = p.Player_Id
ORDER BY v.Venue_Name, rv.venue_rank, p.Player_Name;


-- O14.
-- Which of the given players have consistently performed well in past
-- seasons? (will you use any visualization to solve the problem)
WITH season_batting AS (
    SELECT
        b.Striker AS Player_Id,
        m.Season_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS season_runs
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    GROUP BY b.Striker, m.Season_Id
),
consistent_players AS (
    SELECT
        sb.Player_Id,
        COUNT(*) AS seasons_played,
        ROUND(AVG(sb.season_runs), 2) AS avg_runs_per_season,
        MIN(sb.season_runs) AS worst_season,
        MAX(sb.season_runs) AS best_season,
        ROUND(STDDEV(sb.season_runs), 2) AS runs_stddev
    FROM season_batting sb
    GROUP BY sb.Player_Id
    HAVING COUNT(*) = (SELECT COUNT(DISTINCT Season_Id) FROM Matches)
)
SELECT
    p.Player_Name,
    cp.seasons_played,
    cp.avg_runs_per_season,
    cp.worst_season,
    cp.best_season,
    cp.runs_stddev
FROM consistent_players cp
JOIN Player p
    ON cp.Player_Id = p.Player_Id
ORDER BY cp.avg_runs_per_season DESC, cp.runs_stddev ASC;


-- O15.
-- Are there players whose performance is more suited to specific venues or
-- conditions? (how would you present this using charts?)
WITH top_venue_batters AS (
    SELECT
        b.Striker AS Player_Id,
        m.Venue_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS runs,
        COUNT(*) AS balls,
        ROUND(SUM(COALESCE(b.Runs_Scored, 0)) * 100.0 / COUNT(*), 2) AS strike_rate
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
       AND er.Extra_Type_Id = 2
    WHERE er.Match_Id IS NULL
    GROUP BY b.Striker, m.Venue_Id
    HAVING COUNT(*) >= 60
    ORDER BY strike_rate DESC, runs DESC
    LIMIT 25
)
SELECT
    p.Player_Name,
    v.Venue_Name,
    tv.runs,
    tv.balls,
    tv.strike_rate
FROM top_venue_batters tv
JOIN Player p
    ON tv.Player_Id = p.Player_Id
JOIN Venue v
    ON tv.Venue_Id = v.Venue_Id
ORDER BY tv.strike_rate DESC, tv.runs DESC;



/* =====================================================================
   SUBJECTIVE QUESTIONS
   ===================================================================== */

-- S1.
-- How does the toss decision affect the result of the match? (which
-- visualizations could be used to present your answer better) And is the
-- impact limited to only specific venues?
-- S1A: Overall IPL Toss Decision Win Conversion (Bat vs Field)
SELECT
    td.Toss_Name AS toss_decision,
    COUNT(*) AS matches_decided,
    SUM(CASE WHEN m.Match_Winner = m.Toss_Winner THEN 1 ELSE 0 END) AS toss_winner_wins,
    ROUND(
        SUM(CASE WHEN m.Match_Winner = m.Toss_Winner THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS toss_win_conversion_pct
FROM Matches m
JOIN Toss_Decision td
    ON m.Toss_Decide = td.Toss_Id
WHERE m.Match_Winner IS NOT NULL
GROUP BY td.Toss_Id, td.Toss_Name
ORDER BY toss_win_conversion_pct DESC;

-- S1B: Venue-Wise Toss Decision Impact (>= 5 decided matches for that venue-decision)
SELECT
    v.Venue_Name,
    td.Toss_Name AS toss_decision,
    vt.matches_decided,
    vt.toss_winner_wins,
    ROUND(vt.toss_winner_wins * 100.0 / vt.matches_decided, 2) AS toss_win_conversion_pct
FROM (
    SELECT
        Venue_Id,
        Toss_Decide,
        COUNT(*) AS matches_decided,
        SUM(CASE WHEN Match_Winner = Toss_Winner THEN 1 ELSE 0 END) AS toss_winner_wins
    FROM Matches
    WHERE Match_Winner IS NOT NULL
    GROUP BY Venue_Id, Toss_Decide
    HAVING COUNT(*) >= 5
) vt
JOIN Venue v
    ON vt.Venue_Id = v.Venue_Id
JOIN Toss_Decision td
    ON vt.Toss_Decide = td.Toss_Id
ORDER BY v.Venue_Name, toss_win_conversion_pct DESC;

-- S1C: RCB-Specific Toss Decision & Venue Outcomes
SELECT
    v.Venue_Name,
    td.Toss_Name AS rcb_toss_decision,
    rt.matches_won_toss,
    rt.rcb_wins,
    ROUND(rt.rcb_wins * 100.0 / rt.matches_won_toss, 2) AS rcb_toss_conversion_pct
FROM (
    SELECT
        m.Venue_Id,
        m.Toss_Decide,
        COUNT(*) AS matches_won_toss,
        SUM(CASE WHEN m.Match_Winner = m.Toss_Winner THEN 1 ELSE 0 END) AS rcb_wins
    FROM Matches m
    JOIN Team rcb
        ON m.Toss_Winner = rcb.Team_Id
    WHERE rcb.Team_Name = 'Royal Challengers Bangalore'
      AND m.Match_Winner IS NOT NULL
    GROUP BY m.Venue_Id, m.Toss_Decide
) rt
JOIN Venue v
    ON rt.Venue_Id = v.Venue_Id
JOIN Toss_Decision td
    ON rt.Toss_Decide = td.Toss_Id
ORDER BY rt.matches_won_toss DESC, rcb_toss_conversion_pct DESC;


-- S2.
-- Suggest some of the players who would be best fit for the team.
-- S2A: Top Consistent + High-Strike-Rate Batsmen (>= 3 seasons, >= 300 avg runs)
WITH season_bat AS (
    SELECT
        m.Season_Id,
        b.Striker AS Player_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS season_runs,
        SUM(CASE WHEN er.Match_Id IS NULL THEN 1 ELSE 0 END) AS legal_balls
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
       AND er.Extra_Type_Id = 2
    GROUP BY m.Season_Id, b.Striker
),
shortlist AS (
    SELECT
        Player_Id,
        COUNT(*) AS seasons_played,
        ROUND(AVG(season_runs), 2) AS avg_runs_per_season,
        ROUND(STDDEV(season_runs), 2) AS runs_stddev,
        ROUND(SUM(season_runs) * 100.0 / NULLIF(SUM(legal_balls), 0), 2) AS overall_strike_rate
    FROM season_bat
    GROUP BY Player_Id
    HAVING COUNT(*) >= 3
       AND AVG(season_runs) >= 300
    ORDER BY avg_runs_per_season DESC, overall_strike_rate DESC
    LIMIT 12
)
SELECT
    p.Player_Name,
    s.seasons_played,
    s.avg_runs_per_season,
    s.runs_stddev,
    s.overall_strike_rate
FROM shortlist s
JOIN Player p
    ON s.Player_Id = p.Player_Id
ORDER BY s.avg_runs_per_season DESC, s.overall_strike_rate DESC;

-- S2B: Top Consistent + Economical Wicket-Taking Bowlers (>= 3 seasons, >= 12 avg wickets)
WITH season_bowl AS (
    SELECT
        m.Season_Id,
        b.Bowler AS Player_Id,
        COUNT(wt.Player_Out) AS season_wickets,
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) AS runs_conceded,
        COUNT(*) AS balls_bowled
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    LEFT JOIN Wicket_Taken wt
        ON b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY m.Season_Id, b.Bowler
),
shortlist AS (
    SELECT
        Player_Id,
        COUNT(*) AS seasons_played,
        ROUND(AVG(season_wickets), 2) AS avg_wickets_per_season,
        ROUND(STDDEV(season_wickets), 2) AS wkts_stddev,
        ROUND(SUM(runs_conceded) * 6.0 / NULLIF(SUM(balls_bowled), 0), 2) AS overall_economy
    FROM season_bowl
    GROUP BY Player_Id
    HAVING COUNT(*) >= 3
       AND AVG(season_wickets) >= 12
    ORDER BY avg_wickets_per_season DESC, overall_economy ASC
    LIMIT 12
)
SELECT
    p.Player_Name,
    s.seasons_played,
    s.avg_wickets_per_season,
    s.wkts_stddev,
    s.overall_economy
FROM shortlist s
JOIN Player p
    ON s.Player_Id = p.Player_Id
ORDER BY s.avg_wickets_per_season DESC, s.overall_economy ASC;

-- S2C: Top Wicketkeeper-Batsmen
WITH keepers AS (
    SELECT DISTINCT pm.Player_Id
    FROM Player_Match pm
    JOIN Rolee r
        ON pm.Role_Id = r.Role_Id
    WHERE r.Role_Desc IN ('Keeper', 'CaptainKeeper')
),
wk_bat AS (
    SELECT
        m.Season_Id,
        b.Striker AS Player_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS season_runs,
        SUM(CASE WHEN er.Match_Id IS NULL THEN 1 ELSE 0 END) AS legal_balls
    FROM Ball_by_Ball b
    JOIN keepers k
        ON b.Striker = k.Player_Id
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
       AND er.Extra_Type_Id = 2
    GROUP BY m.Season_Id, b.Striker
),
shortlist AS (
    SELECT
        Player_Id,
        COUNT(*) AS seasons_played,
        ROUND(AVG(season_runs), 2) AS avg_runs_per_season,
        ROUND(SUM(season_runs) * 100.0 / NULLIF(SUM(legal_balls), 0), 2) AS strike_rate
    FROM wk_bat
    GROUP BY Player_Id
    HAVING COUNT(*) >= 3
    ORDER BY avg_runs_per_season DESC, strike_rate DESC
    LIMIT 6
)
SELECT
    p.Player_Name,
    s.seasons_played,
    s.avg_runs_per_season,
    s.strike_rate
FROM shortlist s
JOIN Player p
    ON s.Player_Id = p.Player_Id
ORDER BY s.avg_runs_per_season DESC, s.strike_rate DESC;


-- S3.
-- What are some of the parameters that should be focused on while selecting
-- the players?
-- Parameter 1: Multi-Season Batting Consistency & Strike Rate
WITH bat_stats AS (
    SELECT
        m.Season_Id,
        b.Striker AS Player_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS season_runs,
        SUM(CASE WHEN er.Match_Id IS NULL THEN 1 ELSE 0 END) AS legal_balls
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
       AND er.Extra_Type_Id = 2
    GROUP BY m.Season_Id, b.Striker
),
shortlist AS (
    SELECT
        Player_Id,
        COUNT(*) AS seasons_played,
        ROUND(AVG(season_runs), 2) AS avg_runs_per_season,
        ROUND(STDDEV(season_runs), 2) AS runs_variation,
        ROUND(SUM(season_runs) * 100.0 / NULLIF(SUM(legal_balls), 0), 2) AS strike_rate
    FROM bat_stats
    GROUP BY Player_Id
    HAVING COUNT(*) >= 3
       AND AVG(season_runs) >= 250
    ORDER BY avg_runs_per_season DESC, runs_variation ASC
    LIMIT 15
)
SELECT
    p.Player_Name,
    s.seasons_played,
    s.avg_runs_per_season,
    s.runs_variation,
    s.strike_rate
FROM shortlist s
JOIN Player p
    ON s.Player_Id = p.Player_Id
ORDER BY s.avg_runs_per_season DESC, s.runs_variation ASC;

-- Parameter 2: Multi-Season Bowling Consistency, Overall Economy & Death Economy
WITH bowl_season AS (
    SELECT
        m.Season_Id,
        b.Bowler AS Player_Id,
        COUNT(wt.Player_Out) AS season_wickets,
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) AS total_runs_conceded,
        COUNT(*) AS total_balls,
        SUM(CASE WHEN b.Over_Id BETWEEN 16 AND 20
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) AS death_runs,
        SUM(CASE WHEN b.Over_Id BETWEEN 16 AND 20 THEN 1 ELSE 0 END) AS death_balls
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    LEFT JOIN Wicket_Taken wt
        ON b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY m.Season_Id, b.Bowler
),
shortlist AS (
    SELECT
        Player_Id,
        COUNT(*) AS seasons_played,
        ROUND(AVG(season_wickets), 2) AS avg_wickets_per_season,
        ROUND(STDDEV(season_wickets), 2) AS wickets_variation,
        ROUND(SUM(total_runs_conceded) * 6.0 / NULLIF(SUM(total_balls), 0), 2) AS overall_economy,
        ROUND(SUM(death_runs) * 6.0 / NULLIF(SUM(death_balls), 0), 2) AS death_economy
    FROM bowl_season
    GROUP BY Player_Id
    HAVING COUNT(*) >= 3
       AND AVG(season_wickets) >= 10
    ORDER BY avg_wickets_per_season DESC, overall_economy ASC
    LIMIT 15
)
SELECT
    p.Player_Name,
    s.seasons_played,
    s.avg_wickets_per_season,
    s.wickets_variation,
    s.overall_economy,
    s.death_economy
FROM shortlist s
JOIN Player p
    ON s.Player_Id = p.Player_Id
ORDER BY s.avg_wickets_per_season DESC, s.overall_economy ASC;


-- S4.
-- Which players offer versatility in their skills and can contribute
-- effectively with both bat and ball? (can you visualize the data for the
-- same)
WITH season_bat AS (
    SELECT
        m.Season_Id,
        b.Striker AS Player_Id,
        SUM(COALESCE(b.Runs_Scored, 0)) AS season_runs,
        SUM(CASE WHEN er.Match_Id IS NULL THEN 1 ELSE 0 END) AS legal_balls
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
       AND er.Extra_Type_Id = 2
    GROUP BY m.Season_Id, b.Striker
),
season_bowl AS (
    SELECT
        m.Season_Id,
        b.Bowler AS Player_Id,
        COUNT(wt.Player_Out) AS season_wickets,
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) AS runs_conceded,
        COUNT(*) AS balls_bowled
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    LEFT JOIN Wicket_Taken wt
        ON b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    GROUP BY m.Season_Id, b.Bowler
),
dual_allrounders AS (
    SELECT
        sb.Player_Id,
        COUNT(*) AS dual_seasons,
        ROUND(AVG(sb.season_runs), 2) AS avg_runs_per_season,
        ROUND(SUM(sb.season_runs) * 100.0 / NULLIF(SUM(sb.legal_balls), 0), 2) AS batting_strike_rate,
        ROUND(AVG(sw.season_wickets), 2) AS avg_wickets_per_season,
        ROUND(SUM(sw.runs_conceded) * 6.0 / NULLIF(SUM(sw.balls_bowled), 0), 2) AS bowling_economy
    FROM season_bat sb
    JOIN season_bowl sw
        ON sb.Player_Id = sw.Player_Id
       AND sb.Season_Id = sw.Season_Id
    GROUP BY sb.Player_Id
    HAVING AVG(sb.season_runs) >= 100
       AND AVG(sw.season_wickets) >= 5
)
SELECT
    p.Player_Name,
    da.dual_seasons,
    da.avg_runs_per_season,
    da.batting_strike_rate,
    da.avg_wickets_per_season,
    da.bowling_economy
FROM dual_allrounders da
JOIN Player p
    ON da.Player_Id = p.Player_Id
ORDER BY da.avg_runs_per_season DESC, da.avg_wickets_per_season DESC;


-- S5.
-- Are there players whose presence positively influences the morale and
-- performance of the team? (justify your answer using visualization)
-- S5A: RCB Win % WITH vs WITHOUT Each Player (60 Decided RCB Matches)
WITH rcb_matches AS (
    SELECT
        m.Match_Id,
        t.Team_Id AS rcb_id,
        CASE WHEN m.Match_Winner = t.Team_Id THEN 1.0 ELSE 0.0 END AS rcb_win
    FROM Matches m
    JOIN Team t
        ON t.Team_Name = 'Royal Challengers Bangalore'
    WHERE (m.Team_1 = t.Team_Id OR m.Team_2 = t.Team_Id)
      AND m.Match_Winner IS NOT NULL
),
rcb_totals AS (
    SELECT
        COUNT(*) AS total_matches,
        SUM(rcb_win) AS total_wins
    FROM rcb_matches
)
SELECT
    p.Player_Name,
    COUNT(*) AS matches_with_player,
    rt.total_matches - COUNT(*) AS matches_without_player,
    ROUND(AVG(rm.rcb_win) * 100.0, 2) AS win_pct_with_player,
    ROUND(
        (rt.total_wins - SUM(rm.rcb_win)) * 100.0 / NULLIF(rt.total_matches - COUNT(*), 0),
        2
    ) AS win_pct_without_player,
    ROUND(
        AVG(rm.rcb_win) * 100.0
        - (rt.total_wins - SUM(rm.rcb_win)) * 100.0 / NULLIF(rt.total_matches - COUNT(*), 0),
        2
    ) AS win_pct_uplift
FROM Player_Match pm
JOIN rcb_matches rm
    ON pm.Match_Id = rm.Match_Id
   AND pm.Team_Id = rm.rcb_id
JOIN Player p
    ON pm.Player_Id = p.Player_Id
CROSS JOIN rcb_totals rt
GROUP BY p.Player_Id, p.Player_Name, rt.total_matches, rt.total_wins
HAVING COUNT(*) >= 15
ORDER BY win_pct_uplift DESC, win_pct_with_player DESC, p.Player_Name;

-- S5B: Average RCB Team Score WITH vs WITHOUT Each Player
WITH rcb_matches AS (
    SELECT
        m.Match_Id,
        t.Team_Id AS rcb_id
    FROM Matches m
    JOIN Team t
        ON t.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Team_1 = t.Team_Id
       OR m.Team_2 = t.Team_Id
),
rcb_team_scores AS (
    SELECT
        rm.Match_Id,
        rm.rcb_id,
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) AS team_runs
    FROM rcb_matches rm
    JOIN Ball_by_Ball b
        ON rm.Match_Id = b.Match_Id
       AND b.Team_Batting = rm.rcb_id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    WHERE b.Innings_No IN (1, 2)
    GROUP BY rm.Match_Id, rm.rcb_id
),
score_totals AS (
    SELECT
        COUNT(*) AS total_matches,
        SUM(team_runs) AS total_runs
    FROM rcb_team_scores
)
SELECT
    p.Player_Name,
    COUNT(*) AS matches_with_player,
    ROUND(AVG(rts.team_runs), 2) AS avg_team_runs_with,
    ROUND(
        (st.total_runs - SUM(rts.team_runs)) * 1.0 / NULLIF(st.total_matches - COUNT(*), 0),
        2
    ) AS avg_team_runs_without
FROM Player_Match pm
JOIN rcb_team_scores rts
    ON pm.Match_Id = rts.Match_Id
   AND pm.Team_Id = rts.rcb_id
JOIN Player p
    ON pm.Player_Id = p.Player_Id
CROSS JOIN score_totals st
GROUP BY p.Player_Id, p.Player_Name, st.total_matches, st.total_runs
HAVING COUNT(*) >= 15
ORDER BY avg_team_runs_with DESC;


-- S6.
-- What would you suggest to RCB before going to the mega auction?
-- S6A: Phase-Wise Bowling Economy Gap (RCB vs League)
SELECT
    CASE
        WHEN b.Over_Id BETWEEN 1 AND 6 THEN '1. Powerplay (1-6)'
        WHEN b.Over_Id BETWEEN 7 AND 15 THEN '2. Middle Overs (7-15)'
        ELSE '3. Death Overs (16-20)'
    END AS match_phase,
    ROUND(
        SUM(CASE WHEN b.Team_Bowling = rcb.Team_Id
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) * 6.0
        / NULLIF(SUM(CASE WHEN b.Team_Bowling = rcb.Team_Id THEN 1 ELSE 0 END), 0),
        2
    ) AS rcb_economy,
    ROUND(
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) * 6.0 / COUNT(*),
        2
    ) AS league_economy
FROM Ball_by_Ball b
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No
WHERE b.Innings_No IN (1, 2)
GROUP BY match_phase
ORDER BY match_phase;

-- S6B: Top-3 Star Share vs Rest of RCB Batting Unit
WITH rcb_matches AS (
    SELECT
        m.Match_Id,
        s.Season_Year,
        rcb.Team_Id AS rcb_id
    FROM Matches m
    JOIN Season s
        ON m.Season_Id = s.Season_Id
    JOIN Team rcb
        ON rcb.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Team_1 = rcb.Team_Id
       OR m.Team_2 = rcb.Team_Id
),
star_players AS (
    SELECT Player_Id
    FROM Player
    WHERE Player_Name IN ('V Kohli', 'AB de Villiers', 'CH Gayle')
)
SELECT
    rm.Season_Year,
    SUM(CASE WHEN sp.Player_Id IS NOT NULL THEN COALESCE(b.Runs_Scored, 0) ELSE 0 END) AS top3_runs,
    SUM(CASE WHEN sp.Player_Id IS NULL THEN COALESCE(b.Runs_Scored, 0) ELSE 0 END) AS rest_of_squad_runs,
    ROUND(
        SUM(CASE WHEN sp.Player_Id IS NOT NULL THEN COALESCE(b.Runs_Scored, 0) ELSE 0 END) * 100.0
        / NULLIF(SUM(COALESCE(b.Runs_Scored, 0)), 0),
        2
    ) AS top3_share_pct
FROM rcb_matches rm
JOIN Ball_by_Ball b
    ON rm.Match_Id = b.Match_Id
   AND b.Team_Batting = rm.rcb_id
LEFT JOIN star_players sp
    ON b.Striker = sp.Player_Id
WHERE b.Innings_No IN (1, 2)
GROUP BY rm.Season_Year
ORDER BY rm.Season_Year;

-- S6C: Priority Death-Over Bowler Auction Targets (>= 120 Death Balls)
WITH death_bowlers AS (
    SELECT
        b.Bowler AS Player_Id,
        COUNT(*) AS death_balls,
        COUNT(wt.Player_Out) AS death_wickets,
        ROUND(
            SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) * 6.0 / COUNT(*),
            2
        ) AS death_economy,
        ROUND(COUNT(*) * 1.0 / NULLIF(COUNT(wt.Player_Out), 0), 2) AS death_strike_rate
    FROM Ball_by_Ball b
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    LEFT JOIN Wicket_Taken wt
        ON b.Match_Id = wt.Match_Id
       AND b.Over_Id = wt.Over_Id
       AND b.Ball_Id = wt.Ball_Id
       AND b.Innings_No = wt.Innings_No
       AND wt.Kind_Out NOT IN (3, 5, 9)
    WHERE b.Innings_No IN (1, 2)
      AND b.Over_Id BETWEEN 16 AND 20
    GROUP BY b.Bowler
    HAVING COUNT(*) >= 120
    ORDER BY death_economy ASC, death_wickets DESC
    LIMIT 12
)
SELECT
    p.Player_Name,
    db.death_balls,
    db.death_wickets,
    db.death_economy,
    db.death_strike_rate
FROM death_bowlers db
JOIN Player p
    ON db.Player_Id = p.Player_Id
ORDER BY db.death_economy ASC, db.death_wickets DESC;


-- S7.
-- What do you think could be the factors contributing to the high-scoring
-- matches and the impact on viewership and team strategies
-- S7A: Average First-Innings Score by Venue (incl. Extras)
SELECT
    v.Venue_Name,
    vf.matches,
    vf.avg_first_innings_score
FROM (
    SELECT
        m.Venue_Id,
        COUNT(DISTINCT b.Match_Id) AS matches,
        ROUND(
            SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) * 1.0
            / COUNT(DISTINCT b.Match_Id),
            2
        ) AS avg_first_innings_score
    FROM Ball_by_Ball b
    JOIN Matches m
        ON b.Match_Id = m.Match_Id
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    WHERE b.Innings_No = 1
    GROUP BY m.Venue_Id
) vf
JOIN Venue v
    ON vf.Venue_Id = v.Venue_Id
ORDER BY vf.avg_first_innings_score DESC;

-- S7B: Per-Innings Phase Scoring Summary (Regulation Innings 1 & 2)
WITH innings_phase AS (
    SELECT
        b.Match_Id,
        b.Innings_No,
        SUM(CASE WHEN b.Over_Id BETWEEN 1 AND 6
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) AS pp_runs,
        SUM(CASE WHEN b.Over_Id BETWEEN 7 AND 15
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) AS mid_runs,
        SUM(CASE WHEN b.Over_Id BETWEEN 16 AND 20
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) AS death_runs,
        SUM(CASE WHEN b.Runs_Scored IN (4, 6) THEN b.Runs_Scored ELSE 0 END) AS boundary_runs,
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) AS innings_total
    FROM Ball_by_Ball b
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    WHERE b.Innings_No IN (1, 2)
    GROUP BY b.Match_Id, b.Innings_No
)
SELECT
    ROUND(AVG(pp_runs), 2) AS avg_powerplay_runs,
    MAX(pp_runs) AS max_powerplay_runs,
    ROUND(AVG(mid_runs), 2) AS avg_middle_runs,
    ROUND(AVG(death_runs), 2) AS avg_death_runs,
    MAX(death_runs) AS max_death_runs,
    ROUND(AVG(boundary_runs * 100.0 / NULLIF(innings_total, 0)), 2) AS avg_boundary_share_pct
FROM innings_phase;

-- S7C: Winning Team Runs vs Credited Wickets Taken
SELECT
    m.Match_Id,
    SUM(CASE WHEN b.Team_Batting = m.Match_Winner
             THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) AS winner_runs,
    COUNT(CASE WHEN b.Team_Bowling = m.Match_Winner AND wt.Kind_Out NOT IN (3, 5, 9) THEN 1 END) AS winner_credited_wickets
FROM Matches m
JOIN Ball_by_Ball b
    ON m.Match_Id = b.Match_Id
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No
LEFT JOIN Wicket_Taken wt
    ON b.Match_Id = wt.Match_Id
   AND b.Over_Id = wt.Over_Id
   AND b.Ball_Id = wt.Ball_Id
   AND b.Innings_No = wt.Innings_No
WHERE m.Match_Winner IS NOT NULL
  AND b.Innings_No IN (1, 2)
GROUP BY m.Match_Id
ORDER BY m.Match_Id;


-- S8.
-- Analyze the impact of home-ground advantage on team performance and
-- identify strategies to maximize this advantage for RCB.
-- S8A: Home vs Away Win Percentage
SELECT
    CASE
        WHEN v.Venue_Name = 'M Chinnaswamy Stadium' THEN 'Home'
        ELSE 'Away'
    END AS match_type,
    COUNT(*) AS matches_played,
    SUM(CASE WHEN m.Match_Winner IS NOT NULL THEN 1 ELSE 0 END) AS completed_matches,
    SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) AS wins,
    ROUND(SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS win_pct_all,
    ROUND(
        SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) * 100.0
        / NULLIF(SUM(CASE WHEN m.Match_Winner IS NOT NULL THEN 1 ELSE 0 END), 0),
        2
    ) AS win_pct_completed
FROM Matches m
JOIN Venue v
    ON m.Venue_Id = v.Venue_Id
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
WHERE m.Team_1 = rcb.Team_Id
   OR m.Team_2 = rcb.Team_Id
GROUP BY match_type;

-- S8B: Home vs Away Batting Run Rate & Bowling Economy
WITH rcb_matches AS (
    SELECT
        m.Match_Id,
        rcb.Team_Id AS rcb_id,
        CASE
            WHEN v.Venue_Name = 'M Chinnaswamy Stadium' THEN 'Home'
            ELSE 'Away'
        END AS match_type
    FROM Matches m
    JOIN Venue v
        ON m.Venue_Id = v.Venue_Id
    JOIN Team rcb
        ON rcb.Team_Name = 'Royal Challengers Bangalore'
    WHERE m.Team_1 = rcb.Team_Id
       OR m.Team_2 = rcb.Team_Id
)
SELECT
    rm.match_type,
    ROUND(
        SUM(CASE WHEN b.Team_Batting = rm.rcb_id
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) * 6.0
        / NULLIF(SUM(CASE WHEN b.Team_Batting = rm.rcb_id THEN 1 ELSE 0 END), 0),
        2
    ) AS rcb_batting_run_rate,
    ROUND(
        SUM(CASE WHEN b.Team_Bowling = rm.rcb_id
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) * 6.0
        / NULLIF(SUM(CASE WHEN b.Team_Bowling = rm.rcb_id THEN 1 ELSE 0 END), 0),
        2
    ) AS rcb_bowling_economy
FROM rcb_matches rm
JOIN Ball_by_Ball b
    ON rm.Match_Id = b.Match_Id
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No
WHERE b.Innings_No IN (1, 2)
GROUP BY rm.match_type;


-- S9.
-- Come up with a visual and analytical analysis of the RCB's past season's
-- performance and potential reasons for them not winning a trophy.
-- S9A: RCB Season-Wise Win Percentage (All Fixtures vs Completed Matches)
SELECT
    s.Season_Year,
    COUNT(*) AS matches_played,
    SUM(CASE WHEN m.Match_Winner IS NOT NULL THEN 1 ELSE 0 END) AS completed_matches,
    SUM(CASE WHEN m.Match_Winner IS NULL THEN 1 ELSE 0 END) AS no_results,
    SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) AS wins,
    ROUND(SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS win_pct_all,
    ROUND(
        SUM(CASE WHEN m.Match_Winner = rcb.Team_Id THEN 1 ELSE 0 END) * 100.0
        / NULLIF(SUM(CASE WHEN m.Match_Winner IS NOT NULL THEN 1 ELSE 0 END), 0),
        2
    ) AS win_pct_completed
FROM Matches m
JOIN Season s
    ON m.Season_Id = s.Season_Id
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
WHERE m.Team_1 = rcb.Team_Id
   OR m.Team_2 = rcb.Team_Id
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- S9B: Top-3 Batting Dependency vs Death Economy Benchmark
WITH star_players AS (
    SELECT Player_Id
    FROM Player
    WHERE Player_Name IN ('V Kohli', 'AB de Villiers', 'CH Gayle')
)
SELECT
    s.Season_Year,
    ROUND(
        SUM(CASE WHEN b.Team_Batting = rcb.Team_Id AND sp.Player_Id IS NOT NULL
                 THEN COALESCE(b.Runs_Scored, 0) ELSE 0 END) * 100.0
        / NULLIF(SUM(CASE WHEN b.Team_Batting = rcb.Team_Id THEN COALESCE(b.Runs_Scored, 0) ELSE 0 END), 0),
        2
    ) AS top3_bat_dependency_pct,
    ROUND(
        SUM(CASE WHEN b.Team_Bowling = rcb.Team_Id AND b.Over_Id BETWEEN 16 AND 20
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) * 6.0
        / NULLIF(SUM(CASE WHEN b.Team_Bowling = rcb.Team_Id AND b.Over_Id BETWEEN 16 AND 20 THEN 1 ELSE 0 END), 0),
        2
    ) AS rcb_death_economy,
    ROUND(
        SUM(CASE WHEN b.Over_Id BETWEEN 16 AND 20
                 THEN COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0) ELSE 0 END) * 6.0
        / NULLIF(SUM(CASE WHEN b.Over_Id BETWEEN 16 AND 20 THEN 1 ELSE 0 END), 0),
        2
    ) AS league_death_economy
FROM Ball_by_Ball b
JOIN Matches m
    ON b.Match_Id = m.Match_Id
JOIN Season s
    ON m.Season_Id = s.Season_Id
JOIN Team rcb
    ON rcb.Team_Name = 'Royal Challengers Bangalore'
LEFT JOIN star_players sp
    ON b.Striker = sp.Player_Id
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No
WHERE b.Innings_No IN (1, 2)
  AND (b.Team_Batting = rcb.Team_Id OR b.Over_Id BETWEEN 16 AND 20)
GROUP BY s.Season_Year
ORDER BY s.Season_Year;


-- S10.
-- How would you approach this problem, if the objective and subjective
-- questions weren't given?
WITH team_split AS (
    SELECT
        CASE
            WHEN b.Team_Batting = rcb.Team_Id THEN 'RCB Batting'
            ELSE 'Rest of League (Excl. RCB)'
        END AS scope,
        COUNT(*) AS balls,
        SUM(COALESCE(b.Runs_Scored, 0) + COALESCE(er.Extra_Runs, 0)) AS runs
    FROM Ball_by_Ball b
    JOIN Team rcb
        ON rcb.Team_Name = 'Royal Challengers Bangalore'
    LEFT JOIN Extra_Runs er
        ON b.Match_Id = er.Match_Id
       AND b.Over_Id = er.Over_Id
       AND b.Ball_Id = er.Ball_Id
       AND b.Innings_No = er.Innings_No
    WHERE b.Innings_No IN (1, 2)
    GROUP BY scope
)
SELECT
    scope,
    ROUND(runs * 6.0 / NULLIF(balls, 0), 2) AS run_rate
FROM team_split
UNION ALL
SELECT
    'League Avg (All Teams)' AS scope,
    ROUND(SUM(runs) * 6.0 / NULLIF(SUM(balls), 0), 2) AS run_rate
FROM team_split;


-- S11.
-- In the "Match" table, some entries in the "Opponent_Team" column are
-- incorrectly spelled as "Delhi_Capitals" instead of "Delhi_Daredevils".
-- Write an SQL query to replace all occurrences of "Delhi_Capitals" with
-- "Delhi_Daredevils".
-- Note: In the IPL schema, teams are normalized in `Team(Team_Id, Team_Name)`
-- and referenced by ID (`Team_1`, `Team_2`) inside `Matches`, where Team_Id = 6 is
-- already stored as 'Delhi Daredevils'. On a denormalized `Match` table with
-- `Opponent_Team`, run:
/*
UPDATE `Match`
SET Opponent_Team = 'Delhi_Daredevils'
WHERE Opponent_Team = 'Delhi_Capitals';
*/

SELECT Team_Id, Team_Name
FROM Team
WHERE Team_Name LIKE 'Delhi%';



/* ===================================== END OF FILE ===================================== */
