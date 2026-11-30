# Easyfone Telecom — Customer Churn Analysis

**End-to-end analysis of why a telecom's customers leave — built in SQL, validated in Excel, and presented in Power BI.**

> *Q2 2022 · 7,043 customers · 28.37% churn.* This project takes a raw telecom customer table from messy import all the way to a one-screen executive dashboard and a prioritised set of retention recommendations.

*"Easyfone" is a fictional stand-in name for the anonymised telecom in the [Maven Analytics Telecom Customer Churn](https://www.kaggle.com/datasets/shilongzhuang/telecom-customer-churn-by-maven-analytics) dataset, used throughout for a consistent business narrative.*

---

## TL;DR — Key Findings

| # | Finding | Number |
|---|---------|--------|
| 1 | **Overall churn** in the quarter | **28.37%** (1,869 of 6,589 customers at risk) |
| 2 | **Contract is the single biggest lever** — month-to-month vs two-year | **51.69%** vs **2.58%** churn (~20×) |
| 3 | Contract beats tenure even after controlling for it | Month-to-month churns **30%** even after 4+ years |
| 4 | **Support services make customers "sticky"** | **63.5%** churn with 0 add-ons → **5.3%** with 4 |
| 5 | The premium product churns most | **Fiber Optic 42.1%** vs DSL 19.97% |
| 6 | Why they leave | **45% to a competitor**; ~12% over support attitude (the controllable one) |

**The headline:** Easyfone's core retention problem is the **high-paying, fiber, month-to-month customer with no add-on services**. Two of the strongest levers — contract length and service bundling — are things the business can actually act on.

---

## Business Question

Churn = customers who left by the end of a measured period (here, **Q2 2022, Apr–Jun**).

Only customers who were *already* customers at the start of the quarter are counted. New joiners are excluded — they couldn't have churned yet, and including them would make the company look healthier than it is. That gives:

> **Churn rate = 1,869 churned ÷ 6,589 at-risk = 28.37%** — about 28 of every 100 starting customers left by quarter-end.

The goal: find **who** is leaving, **why**, and **what Easyfone can do about it**.

---

## The Data

- **Source:** Maven Analytics Telecom Customer Churn (Kaggle) — 7,043 customers, 38 columns.
- **Grain:** one row per customer, with demographics, services subscribed, account/contract details, billing, and (for churned customers) a stated churn reason.
- **Files:** `data/telecom_customer_churn.csv` (raw), `data/telecom_data_dictionary.csv`, `data/telecom_zipcode_population.csv`.

---

## Tools & Approach

| Stage | Tool | Why |
|-------|------|-----|
| **Clean & analyse** | MySQL | Load, clean, normalise, and run the core analysis with JOINs, subqueries, and window functions |
| **Cross-check** | Excel | Independently validate the headline numbers against the *untouched* source CSV — the **workbench** |
| **Present** | Power BI | Turn the validated findings into a one-screen stakeholder dashboard — the **stage** |

A deliberate division of labour: **Excel is the workbench** (explore and verify), **Power BI is the stage** (present to stakeholders). Each number on the dashboard was first derived in SQL and then independently reproduced in Excel before it was ever visualised.

### Data modelling
The flat `churn` table was **normalised into four linked tables** (`customers`, `services`, `billing`, `account`), carved out with `INSERT INTO … SELECT` and joined on `customer_id`. (Zip-code population was joined onto customers in Excel with `XLOOKUP`.) This wasn't strictly necessary for the numbers — it was done to demonstrate **multi-table JOINs and window functions** on a realistic schema. See `sql/03_normalise_tables.sql` and `sql/04_analysis.sql`.

---

## Data Cleaning (the part that matters most)

**The import that silently dropped 2,208 rows.** The first load via the MySQL Workbench Table Data Import Wizard brought in only **4,835 of 7,043 rows** — caught by reconciling the row count against the source file.

The cause: the wizard typed two columns as numeric —
- `Avg Monthly GB Download` (1,526 blank rows)
- `Avg Monthly Long Distance Charges` (682 blank rows)

— and silently rejected every row where those fields were blank, because a number column can't hold an empty value. (These blanks aren't errors: they're customers with no internet or no phone service, so the field doesn't apply to them.)

**The fix:** load from a generated `INSERT` script into a table with **explicit column types where blanks map to `NULL`**, so no row is thrown away. After loading, **every row count and key column total was reconciled against the original CSV** before any analysis began — see `sql/02_reconciliation_checks.sql`.

**One export quirk:** exporting the table from MySQL for Power BI wrote `NULL` values as the literal text "NULL". It didn't change any result (those rows were filtered out where it mattered), but it's why the dashboard's Internet Type slicer needed its "NULL" option removed.

> *Lesson baked into the whole project: never trust a load you haven't reconciled. A query that runs without error can still be built on half the data.*

**The 120 negative monthly charges.** 120 customers show a monthly charge between **−1 and −10** (tidy whole numbers). My first hypothesis was a prior-month credit/refund. It doesn't hold up: only 14 of 120 have *any* refund, the values are round numbers far below the lowest normal bill ($18.25), they aren't tied to any offer, and their churn (26.3%) and tenure look normal versus everyone else (28.4%). **Decision: keep the rows, flag them as an unexplained data quirk, don't let them drive any conclusion.** (A non-finding, tested and documented rather than ignored.)

---

## Analysis & Findings

### 1. Who leaves — Contract type is the dominant signal

| Contract | Churn rate |
|----------|-----------|
| Month-to-Month | **51.69%** |
| One Year | 10.88% |
| Two Year | 2.58% |

Month-to-month customers churn roughly **20× the two-year rate** — the strongest single signal in the data.

### 2. …and it holds even after controlling for tenure

Churn falls steadily the longer a customer stays (0–12 months: **59.87%** → 49–72 months: **9.51%**), so tenure clearly matters. But the obvious objection is *"month-to-month customers are just newer."* The contract × tenure grid tests that directly:

| Contract \ Tenure | 0–12 | 13–24 | 25–48 | 49–72 |
|---|---|---|---|---|
| **Month-to-Month** | 68.04% | 40.52% | 36.92% | **30.07%** |
| One Year | 10.66% | 7.44% | 10.07% | 12.75% |
| Two Year | 0.00% | 0.00% | 1.80% | 3.23% |

The same grid, built independently in Excel with `COUNTIFS` and a colour scale:

![Excel heat map: churn rate by contract and tenure](images/excel_heatmap.png)

Even at **4+ years of tenure**, month-to-month customers still churn **30%** — worse than a brand-new one-year customer (10.66%). And at the other end, not one of the 228 two-year customers in their first two years left. **Contract type beats tenure at every tenure level.** Month-to-month is Easyfone's core retention problem.

### 3. Support services make customers "sticky" — the most actionable finding

Counting how many of four sticky services a customer holds (online security, online backup, device protection, premium tech support), among internet customers:

| Support add-ons | Churn rate |
|---|---|
| 0 | **63.5%** |
| 1 | 41.6% |
| 2 | 24.3% |
| 3 | 12.5% |
| 4 | **5.3%** |

A clean staircase — roughly **12× lower churn** from zero add-ons to four. Unlike contract or tenure (hard to change), **add-on adoption is a lever the business can pull** through bundling and upsell. This is the finding that turns analysis into a concrete action.

### 4. The premium product churns the most

| Internet type | Churn rate |
|---|---|
| Fiber Optic | **42.13%** |
| Cable | 27.52% |
| DSL | 19.97% |
| No internet | 8.41% |

The surprise: Easyfone's most expensive product, fiber, churns ~2× DSL. Combined with the earlier threads, the **at-risk profile** emerges: *high-paying + fiber + month-to-month, with no add-ons.*

### 5. Why they leave

Among the 1,869 churned customers:

| Reason category | Share |
|---|---|
| Competitor | **45.0%** |
| Dissatisfaction | 17.17% |
| Attitude | 16.80% |
| Price | 11.29% |
| Other | 9.74% |

The useful cut here is **external vs. controllable**:
- **External** (competitor had better devices/offers, price) — Easyfone can respond but not fully control. ~56% when competition and price are combined.
- **Controllable** — the single specific reason *"attitude of support person"* alone accounts for **~12% (11.77%) of churners**. Easyfone **owns this entirely**. It's the fastest, cheapest lever to pull.

### 6. The revenue angle

Churn isn't just a customer-count problem. Customers who stayed account for **82.5% of total revenue**. Churned customers pay a **higher average monthly bill** ($73.35 vs $61.74) but over **less than half the tenure** (17.98 vs 41.04 months) — so Easyfone loses both customer *count* and *above-average revenue per customer*. (Calculated in SQL and reproduced in Excel with `SUMIFS` and `AVERAGEIFS`.)

---

## Recommendations

1. **Fix customer support first.** Support attitude drives ~12% of churn and is 100% within Easyfone's control — the cheapest, fastest win. *(Root-cause hypothesis, to be tested with internal ops/training data: sales pressure crowding out problem-solving, or staff not trained to listen-analyse-act in the customer's interest.)*
2. **Drive add-on adoption.** Bundle or discount security, tech support, backup, and device protection. Each service a customer takes is associated with a large drop in churn — a genuine, actionable retention lever.
3. **Pilot a mid-length contract.** Test a quarterly or half-yearly plan as a cheap experiment to move month-to-month customers up the commitment ladder.
4. **Investigate fiber and Offer E with external data.** Fiber's high churn and the toxic "Offer E" (below) both point outward — they need competitor pricing/speed and promo-cohort data this dataset doesn't contain.

---

## Caveats & Limitations

Keeping findings honest and separating what the data *shows* from what it only *suggests*:

- **Association, not causation.** Low two-year churn could be contract lock-in **or** loyal customers self-selecting into long contracts. The same self-selection caveat applies to the add-on "stickiness" finding. These are strong associations, not proven cause.
- **Some explanations are hypotheses, not findings.** Why fiber churns most (competition, speed/price gaps, discount-chasing deal-hoppers) cannot be tested with this dataset — it would need external competitor and pricing data. Flagged as hypotheses.
- **The "Offer" signal is mostly a proxy.** Raw churn by offer looked like the biggest lever in the data, but offers are heavily tied to contract type (Offer A → mostly two-year, Offer E → ~90% month-to-month). *However*, **Offer E survives the control** — within month-to-month customers it still churns **74.6%** vs 25–41% for the other offers, suggesting it independently attracts churn-prone, discount-driven customers. Worth a closer look; not a clean standalone finding.
- **One quarter.** This is a single-period snapshot, not a trend.

---

## Repository Structure

```
easyfone-churn-analysis/
├── README.md
├── sql/
│   ├── 01_create_and_load.sql        # typed schema + all 7,043 rows (blanks → NULL)
│   ├── 02_reconciliation_checks.sql  # row counts, NULL checks, control totals vs source CSV
│   ├── 03_normalise_tables.sql       # split into 4 linked tables
│   └── 04_analysis.sql               # the full analysis (JOINs, subqueries, window functions)
├── excel/
│   └── telecom_customer_churn.xlsx   # independent validation + formula/pivot analysis
├── powerbi/
│   └── easyfone_churn.pbix           # interactive dashboard
├── data/
│   ├── telecom_customer_churn.csv
│   ├── telecom_data_dictionary.csv
│   └── telecom_zipcode_population.csv
└── images/
    ├── powerbi_dashboard.png
    └── excel_heatmap.png
```

## Dashboard

*(Not published to the Power BI Service — open `powerbi/easyfone_churn.pbix` in Power BI Desktop for the interactive version.)*

![Power BI Churn Dashboard](images/powerbi_dashboard.png)

The one-screen dashboard reads top-to-bottom as a story: KPIs → **who** leaves (contract, contract × tenure) → **why** (churn reasons) → **what to do** (support-services stickiness), with an Internet Type slicer for interactivity.

---

## What this project demonstrates

- **SQL:** typed loading, load reconciliation, normalisation into a relational schema, multi-table JOINs, subqueries, and window functions (`SUM(COUNT(*)) OVER ()` for percent-of-total; `PARTITION BY` for per-group totals).
- **Excel:** independent validation against source, `COUNTIFS`/`SUMIFS`/`AVERAGEIFS` as GROUP BY, named ranges, `XLOOKUP` as a JOIN, PivotTables, and a conditional-formatted heat map.
- **Power BI:** DAX measures, a calculated column, an interactive slicer, a conditional-formatted matrix, and **dashboard design judgment** — what belongs on a one-screen view and what doesn't.
- **Analytical rigor:** reconciling every load, controlling for confounds (contract vs tenure), and separating findings from hypotheses.

---

## Author

**Arpit Arora** — Background in commercial analysis, sales and consulting, now moving into data analytics. This project is part of that move: a full analysis built end to end, from raw data to recommendations.

[LinkedIn](https://www.linkedin.com/in/arpitarora25) · [GitHub](https://github.com/arpitaroraac-hub) · [Email](mailto:arpitarora.ac@gmail.com)

*Dataset: Maven Analytics / Kaggle.*
