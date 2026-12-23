# IT Help Desk — Agent Workload & Training Level Effectiveness

**SQL + Power BI** analysis of **35,000 IT support cases** and **24,479 customer satisfaction responses**, built to answer one question for an HR–IT workforce planning team:

> Does an agent's training level relate to customer satisfaction — and how is workload actually distributed across the team?

**Tools:** MySQL 8 · Power BI Desktop  
**Author:** Swayam Nain — [LinkedIn](https://www.linkedin.com/in/swayam-nain-192986280/) · [GitHub](https://github.com/SKIPUPu)

---

## Dataset

| Table | Grain | Rows | Key columns |
|---|---|---:|---|
| `IT_Help_Desk_Case_Info.csv` | one row per support case | 35,000 | Case_Id, Case_Type, Case_Area, Case_Severity, Case_sent_time, Case_resolution_time, Requester_ID, Requester_Seniority, Case_Priority, Service_Agent ID, Agent_Training_Level, Case_Call_Duration_mins |
| `Customer_Satisfaction.csv` | one row per case with a satisfaction response | 24,479 | Case_Id, Requester_ID, Service_Agent_ID, Satisfaction_Score (1–10) |

- **50 agents**, three training levels: `0_No training`, `1_Minimal training`, `2_Sufficient training`.
- **24,479 of 35,000 cases (69.9%)** have a satisfaction response.
- Satisfaction score is on a **1–10** scale; overall average across all responses is **7.12**.
- `Case_sent_time` arrives in two date formats (`dd-mm-yyyy hh:ii:ss` and `m/d/yyyy hh:ii`) and has to be parsed before any time-based analysis.

---

## Key findings

### 1. Satisfaction moves sharply with training level

| Agent training level | Cases handled | Share of cases | Avg satisfaction (1–10) | Satisfaction responses |
|---|---:|---:|---:|---:|
| 2_Sufficient training | 15,501 | 44.3% | **9.00** | 13,657 |
| 1_Minimal training | 9,540 | 27.3% | **6.23** | 4,848 |
| 0_No training | 9,959 | 28.5% | **3.56** | 5,974 |
| **Total** | **35,000** | **100%** | **7.12** | **24,479** |

- The gap between sufficiently trained (9.00) and untrained (3.56) agents is **5.44 points on a 10-point scale**.
- **9,959 cases (28.5%)** were handled by untrained agents — the largest addressable group.

### 2. Workload is not the problem — it is evenly spread
- 50 agents handled 666–730 cases each, with a mean of **700**.
- **25 of 50 agents** are above the average; the busiest agent handled 730 cases (just 4.3% above the mean).
- Conclusion: there is no meaningful workload imbalance to rebalance. Training is the more plausible lever.

### 3. Call duration is stable
- Monthly average call duration in 2022 stayed between **6.51 and 7.05 minutes**.
- Month-over-month changes stayed within **−0.47 to +0.43 minutes** — no sustained drift.

### 4. Caveats I would flag to a stakeholder
- **Response rate differs by training level** — 88.1% for sufficient training, 60.0% for no training, 50.8% for minimal training. Satisfaction averages therefore describe the cases that *got a response*; silent cases could differ.
- This is **correlation, not proof of causation**. Training level was not randomly assigned; agents with stronger performance may have been selected for more training.
- Untrained agents handling 28.5% of cases is the clearest action point: a controlled training rollout with satisfaction tracked before/after would test the effect properly.

---

## Repository structure

```
it-help-desk-performance-analysis/
├── README.md
├── data/
│   ├── Customer_Satisfaction.csv
│   └── IT_Help_Desk_Case_Info.csv
├── powerbi/
│   └── it_help_desk_dashboard.pbix
└── sql/
    └── it_help_desk_analysis.sql
```

---

## SQL analysis

`sql/it_help_desk_analysis.sql` contains the seven business tasks:

1. Total cases handled by each agent training level
2. Agents with an above-average case load (CTE + window `AVG`)
3. Percentage of cases handled by untrained agents
4. Rank agents by total case load (`RANK`)
5. Average satisfaction score per training level, ranked (`RANK` + `AVG` over a join)
6. Month-over-month change in average call duration (`STR_TO_DATE` for two formats + `LAG`)
7. Agent with the highest case load each month (`RANK() OVER (PARTITION BY year, month)`)

---

## Power BI dashboard

`powerbi/it_help_desk_dashboard.pbix` is the interactive report built on the same two tables. It has three pages:

1. **Overview** — six KPI cards (Total Cases Handled, Average Cases per Agent, Average Satisfaction Score, % Cases Handled by Untrained Agents, Total Active Agents, Agent Utilisation Rate) with Training Level and Case Priority slicers.
2. **Training & satisfaction** — clustered bar chart of Average Satisfaction Score by Agent Training Level, plus an agent-level table (agent ID, training level, avg satisfaction, total cases, workload rank).
3. **Workload breakdown** — pivot table of cases by agent and case type, pie chart of case share by training level, decomposition tree (training level → case priority → case area), and Case Area / Case Type slicers.

Measures include Total Cases Handled, Average Satisfaction Score, % Cases Untrained Agents, Average Cases per Agent, Total Active Agents, Agent Utilisation Rate and Workload Rank.

> GitHub cannot preview `.pbix` files. Download the file and open it in **Power BI Desktop** to explore the report. The Power BI file embeds the data model, so it works without connecting to a database.

---

## How to reproduce

1. Import `data/IT_Help_Desk_Case_Info.csv` and `data/Customer_Satisfaction.csv` into MySQL as `it_help_desk_case_info` and `customer_satisfaction`.
2. Run `sql/it_help_desk_analysis.sql` (e.g. `SOURCE sql/it_help_desk_analysis.sql;`).
3. Open `powerbi/it_help_desk_dashboard.pbix` in Power BI Desktop.

---

## What I would do next

- Add response-rate and satisfaction-distribution views to the dashboard, not just averages.
- Break satisfaction down by `Case_Type` and `Case_Priority` to check whether training matters more for complex cases.
- If historical training cohorts exist, run a before/after comparison to move from correlation toward causality.
