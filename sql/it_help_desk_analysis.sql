-- ============================================================
-- IT Help Desk — Agent Workload & Training Level Effectiveness
-- SQL analysis: 7 business tasks
-- Dialect: MySQL 8+
--
-- Tables used:
--   it_help_desk_case_info   (Case_Id, Case_Type, Case_Area,
--                             Case_Severity, Case_sent_time,
--                             Case_resolution_time, Requester_ID,
--                             Requester_Seniority, Case_Priority,
--                             `Service_Agent ID`, Agent_Training_Level,
--                             Case_Call_Duration_mins)
--   customer_satisfaction    (Case_Id, Requester_ID,
--                             Service_Agent_ID, Satisfaction_Score)
--
-- Training levels: 0_No training | 1_Minimal training | 2_Sufficient training
-- Satisfaction score is on a 1–10 scale.
-- ============================================================


-- ------------------------------------------------------------
-- Business Task 1: Total number of cases handled by each
-- agent training level.
-- ------------------------------------------------------------
SELECT Agent_Training_Level,
       COUNT(Case_Id) AS total_cases
FROM it_help_desk_case_info
GROUP BY Agent_Training_Level
ORDER BY Agent_Training_Level;


-- ------------------------------------------------------------
-- Business Task 2: Agents with an above-average case load.
-- (Average = mean cases per agent across all 50 agents.)
-- ------------------------------------------------------------
WITH agent_workload AS (
    SELECT `Service_Agent ID`,
           COUNT(Case_Id) AS case_count
    FROM it_help_desk_case_info
    GROUP BY `Service_Agent ID`
),
workload_with_avg AS (
    SELECT `Service_Agent ID`,
           case_count,
           ROUND(AVG(case_count) OVER (), 2) AS overall_avg_case_load
    FROM agent_workload
)
SELECT `Service_Agent ID`,
       case_count,
       overall_avg_case_load
FROM workload_with_avg
WHERE case_count > overall_avg_case_load
ORDER BY case_count DESC;


-- ------------------------------------------------------------
-- Business Task 3: Percentage of all cases handled by
-- untrained (0_No training) agents.
-- ------------------------------------------------------------
SELECT COUNT(Case_Id) AS total_cases,
       SUM(CASE WHEN Agent_Training_Level = '0_No training' THEN 1 ELSE 0 END) AS untrained_cases,
       ROUND(
           SUM(CASE WHEN Agent_Training_Level = '0_No training' THEN 1 ELSE 0 END) * 100.0
           / COUNT(Case_Id),
           2
       ) AS untrained_pct
FROM it_help_desk_case_info;


-- ------------------------------------------------------------
-- Business Task 4: Rank agents by total case load (highest first).
-- ------------------------------------------------------------
SELECT `Service_Agent ID`,
       COUNT(Case_Id) AS case_count,
       RANK() OVER (ORDER BY COUNT(Case_Id) DESC) AS rank_
FROM it_help_desk_case_info
GROUP BY `Service_Agent ID`
ORDER BY rank_;


-- ------------------------------------------------------------
-- Business Task 5: Average satisfaction score per agent training
-- level, ranked from highest to lowest.
-- Only cases that have a satisfaction response are included
-- (inner join): 24,479 of 35,000 cases.
-- ------------------------------------------------------------
SELECT c.Agent_Training_Level,
       ROUND(AVG(s.Satisfaction_Score), 2) AS avg_satisfaction_score,
       RANK() OVER (ORDER BY AVG(s.Satisfaction_Score) DESC) AS satisfaction_rank
FROM it_help_desk_case_info c
JOIN customer_satisfaction s
  ON c.Case_Id = s.Case_Id
GROUP BY c.Agent_Training_Level
ORDER BY satisfaction_rank;


-- ------------------------------------------------------------
-- Business Task 6: Month-over-month change in average case call
-- duration.
-- Case_sent_time arrives in two formats ('dd-mm-yyyy hh:ii:ss'
-- and 'm/d/yyyy hh:ii'), so both are parsed to a real datetime
-- before grouping by year and month.
-- ------------------------------------------------------------
WITH cleaned_dates AS (
    SELECT CASE
               WHEN Case_sent_time LIKE '%-%' THEN STR_TO_DATE(Case_sent_time, '%d-%m-%Y %H:%i:%s')
               WHEN Case_sent_time LIKE '%/%' THEN STR_TO_DATE(Case_sent_time, '%c/%e/%Y %H:%i')
           END AS sent_time_clean,
           Case_Call_Duration_mins
    FROM it_help_desk_case_info
),
monthly_avg AS (
    SELECT YEAR(sent_time_clean) AS `Year`,
           MONTH(sent_time_clean) AS `Month`,
           ROUND(AVG(Case_Call_Duration_mins), 2) AS avg_call_duration_mins
    FROM cleaned_dates
    GROUP BY YEAR(sent_time_clean), MONTH(sent_time_clean)
)
SELECT `Year`,
       `Month`,
       avg_call_duration_mins,
       LAG(avg_call_duration_mins) OVER (ORDER BY `Year`, `Month`) AS prev_month_avg,
       ROUND(
           avg_call_duration_mins - LAG(avg_call_duration_mins) OVER (ORDER BY `Year`, `Month`),
           2
       ) AS mom_change
FROM monthly_avg
ORDER BY `Year`, `Month`;


-- ------------------------------------------------------------
-- Business Task 7: Agent with the highest case load for each month.
-- ------------------------------------------------------------
WITH cleaned_dates AS (
    SELECT CASE
               WHEN Case_sent_time LIKE '%-%' THEN STR_TO_DATE(Case_sent_time, '%d-%m-%Y %H:%i:%s')
               WHEN Case_sent_time LIKE '%/%' THEN STR_TO_DATE(Case_sent_time, '%c/%e/%Y %H:%i')
           END AS sent_time_clean,
           `Service_Agent ID`,
           Case_Id
    FROM it_help_desk_case_info
),
monthly_agent_count AS (
    SELECT YEAR(sent_time_clean) AS `Year`,
           MONTH(sent_time_clean) AS `Month`,
           `Service_Agent ID`,
           COUNT(Case_Id) AS case_count,
           RANK() OVER (
               PARTITION BY YEAR(sent_time_clean), MONTH(sent_time_clean)
               ORDER BY COUNT(Case_Id) DESC
           ) AS monthly_rank
    FROM cleaned_dates
    GROUP BY YEAR(sent_time_clean), MONTH(sent_time_clean), `Service_Agent ID`
)
SELECT `Year`, `Month`, `Service_Agent ID`, case_count
FROM monthly_agent_count
WHERE monthly_rank = 1
ORDER BY `Year`, `Month`, `Service_Agent ID`;
