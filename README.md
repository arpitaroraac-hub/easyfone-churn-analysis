# Easyfone Telecom: Customer Churn Analysis

Why are a telecom's customers leaving, and what can the company do about it? I worked through that question in SQL, checked my numbers in Excel, and built a Power BI dashboard to present what I found.

**Q2 2022 | 7,043 customers | 28.37% churn**

I spent two years as a business consultant at Telstra, working with small-business customers, so I've seen from the customer-facing side why people stay with a telecom or leave. This project let me look at the same question through the data.

The data is the [Maven Analytics Telecom Customer Churn](https://www.kaggle.com/datasets/shilongzhuang/telecom-customer-churn-by-maven-analytics) dataset from Kaggle. The company in it isn't named, so I called it "Easyfone" to make the write-up easier to follow.

![Power BI churn dashboard](images/powerbi_dashboard.png)

---

## Key findings

| Finding | Number |
|---|---|
| Monthly revenue lost to churn | about $137,000 (what the customers who left were paying each month) |
| Overall churn in the quarter | 28.37% (1,869 of 6,589 customers) |
| Month-to-month vs two-year contracts | 51.69% vs 2.58% churn |
| Month-to-month customers who've stayed 4+ years | still 30% churn |
| Internet customers with 0 support add-ons vs all 4 | 63.5% vs 5.3% churn |
| Fiber optic (the premium product) | 42.13% churn, about double DSL |
| Churned customers who left for a competitor | 45% |

In short, the customers Easyfone loses most are on month-to-month contracts, often on fiber, often paying more than average, and usually without any support add-ons. Two of those things (contract length and add-ons) are things the company can actually change.

---

## How I measured churn

Churn here means customers who left during Q2 2022 (April to June). I only counted people who were already customers at the start of the quarter. The 454 customers who joined during the quarter couldn't have left yet, and counting them would make the churn rate look better than it really is.

So the churn rate is 1,869 churned out of 6,589 at the start, which is 28.37%. Roughly 28 out of every 100 customers left within three months.

---

## Data

- 7,043 customers, 38 columns: demographics, services, contract and account details, billing, and a churn reason for those who left
- `data/telecom_customer_churn.csv` is the original file, plus a data dictionary and a zip code population table

---

## Tools and approach

- **MySQL** to load, clean and analyse the data
- **Excel** to check the main numbers against the original CSV, without touching anything from MySQL
- **Power BI** to present the results on one screen

I thought of Excel as the workbench (checking and exploring) and Power BI as the stage (showing it to someone else). Every number on the dashboard came out of SQL first and was reproduced in Excel before it went into a chart.

I also split the flat table into four linked tables (`customers`, `services`, `billing`, `account`) so I could practise JOINs and window functions on a more realistic setup. The zip code population was joined to customers in Excel with XLOOKUP.

---

## Data cleaning

**The import that lost 2,208 rows.** My first load through the MySQL Workbench import wizard only brought in 4,835 of the 7,043 rows. I only noticed because the row count didn't match. The wizard had set two columns (`Avg Monthly GB Download` and `Avg Monthly Long Distance Charges`) as numbers, and it quietly rejected every row where they were blank. Those blanks were customers without internet or without phone service, so the field just didn't apply to them.

I fixed it by loading the data through an INSERT script into a table with proper column types, where blanks become NULL. Then I checked the row counts and column totals against the original CSV before doing any analysis (`sql/02_reconciliation_checks.sql`). Since then I check the row count after every load.

**120 negative monthly charges.** Some customers have a monthly charge between -1 and -10. My first guess was that they'd overpaid the month before and got a credit. That didn't hold up: only 14 of the 120 had any refund, the amounts are tidy whole numbers well below the lowest real bill ($18.25), they're not linked to any offer, and these customers churn and stay about the same as everyone else (26.3% vs 28.4%). I kept the rows and treated them as an unexplained quirk that doesn't affect any conclusion.

**NULL as text.** When I exported the table from MySQL for Power BI, the empty values came out as the word "NULL". It didn't change any results, but it's why I had to remove a "NULL" option from the Internet Type filter on the dashboard.

---

## What I found

### 1. Contract type matters most

| Contract | Churn rate |
|---|---|
| Month-to-Month | 51.69% |
| One Year | 10.88% |
| Two Year | 2.58% |

Month-to-month customers churn about 20 times more than two-year customers. Nothing else in the data comes close.

### 2. It's not just because month-to-month customers are newer

Churn does drop the longer someone stays (59.87% in the first year, down to 9.51% after four years). So my next question was whether contract only looked important because month-to-month customers tend to be newer. I split churn by contract and tenure together to check:

| Contract \ Tenure (months) | 0-12 | 13-24 | 25-48 | 49-72 |
|---|---|---|---|---|
| Month-to-Month | 68.04% | 40.52% | 36.92% | 30.07% |
| One Year | 10.66% | 7.44% | 10.07% | 12.75% |
| Two Year | 0.00% | 0.00% | 1.80% | 3.23% |

Here's the same grid in Excel:

![Excel heat map: churn rate by contract and tenure](images/excel_heatmap.png)

Even after four years, month-to-month customers churn at 30%. That's higher than one-year customers in their very first year. And not one of the 228 two-year customers in their first two years left. So contract type holds up even when you compare people with the same tenure.

### 3. Support add-ons keep customers

For internet customers, I counted how many of these four services each person had: online security, online backup, device protection and premium tech support.

| Add-ons | Churn rate |
|---|---|
| 0 | 63.5% |
| 1 | 41.6% |
| 2 | 24.3% |
| 3 | 12.5% |
| 4 | 5.3% |

Churn drops with every extra service. This was the most useful finding for me, because unlike contract length or tenure, it's something the company can push through bundles and upselling.

### 4. Fiber churns the most

| Internet type | Churn rate |
|---|---|
| Fiber Optic | 42.13% |
| Cable | 27.52% |
| DSL | 19.97% |
| No internet | 8.41% |

I didn't expect the most expensive product to have the highest churn, about double DSL.

### 5. Why people leave

Of the 1,869 customers who left:

| Reason category | Share |
|---|---|
| Competitor | 45.00% |
| Dissatisfaction | 17.17% |
| Attitude | 16.80% |
| Price | 11.29% |
| Other | 9.74% |

I split these into what Easyfone can control and what it can't. Competitors having better devices or offers, and price, make up around 56%. The company can respond to those but can't control them. "Attitude of support person" on its own accounts for 11.77% of everyone who left, and that one is completely in Easyfone's hands.

### 6. Revenue

Customers who stayed bring in 82.5% of total revenue. The ones who left actually paid more per month on average ($73.35 vs $61.74), but stayed less than half as long (17.98 vs 41.04 months). So Easyfone is losing some of its higher-paying customers early. I calculated this in SQL and repeated it in Excel with SUMIFS and AVERAGEIFS. Multiplying it out (1,869 customers at $73.35 a month), the customers who left were paying about $137,000 a month between them.

---

## The Power BI measures

GitHub can't open a .pbix file, so here are the main calculations behind the dashboard. The table is the flat churn export from MySQL.

```dax
-- churned customers. the + 0 makes it show 0 instead of blank when nobody left
Churned customers =
CALCULATE(COUNTROWS('full table CSV(PB)'), 'full table CSV(PB)'[customer_status] = "Churned") + 0

-- customers at the start of the quarter (everyone except those who joined during it)
Customer at start =
CALCULATE(COUNTROWS('full table CSV(PB)'), 'full table CSV(PB)'[customer_status] <> "Joined")

Churn rate = DIVIDE([Churned customers], [Customer at start])
```

Two calculated columns for grouping:

```dax
Tenure Band =
SWITCH(
    TRUE(),
    'full table CSV(PB)'[tenure_in_months] <= 12, "0-12",
    'full table CSV(PB)'[tenure_in_months] <= 24, "13-24",
    'full table CSV(PB)'[tenure_in_months] <= 48, "25-48",
    "49-72"
)

-- how many of the 4 support services a customer has (0 to 4)
Support Add-ons =
  IF('full table CSV(PB)'[online_security] = "Yes", 1, 0)
+ IF('full table CSV(PB)'[online_backup] = "Yes", 1, 0)
+ IF('full table CSV(PB)'[device_protection_plan] = "Yes", 1, 0)
+ IF('full table CSV(PB)'[premium_tech_support] = "Yes", 1, 0)
```

Because the churn rate is a measure, the same formula works on every chart. It recalculates for each contract type, tenure band or add-on count, and for whichever internet type is picked in the filter.

---

## Recommendations

1. **Fix customer support first.** It's behind about 12% of churn and it's fully within the company's control. From my time at Telstra, my guess is that either sales targets are crowding out actual problem-solving, or staff aren't trained to properly listen and act in the customer's interest. That's a hypothesis; testing it would need internal training and performance data.
2. **Push support add-ons.** Bundle or discount security, backup, device protection and tech support. Customers with more of them leave far less often.
3. **Try a middle contract option.** A quarterly or six-month plan could be a cheap experiment to move month-to-month customers towards a longer commitment.
4. **Look into fiber and Offer E with outside data.** Both need information this dataset doesn't have, like competitor pricing and how each promotion was run.

---

## Limitations

- **These are associations, not proof of cause.** Two-year customers might churn less because they're locked in, or because people who were never planning to leave are the ones who sign long contracts. The same could be true of add-ons.
- **My reasons for fiber churn are guesses.** It could be strong competition, Easyfone's fiber falling behind on speed or price, or people chasing introductory deals. This dataset can't test any of those.
- **The offer results are mostly explained by contract type.** Churn by offer looked huge at first (Offer E 67.6%, Offer A 6.7%), but Offer A customers are mostly on two-year contracts and Offer E customers are mostly month-to-month. Even so, within month-to-month customers Offer E still churns 74.6%, compared with 25-41% for the other offers. That's worth a closer look, but it's not a clean finding on its own.
- **It's one quarter of data**, so there's no trend over time.

---

## Files

```
easyfone-churn-analysis/
├── README.md
├── sql/
│   ├── 01_create_and_load.sql        # table setup and all 7,043 rows
│   ├── 02_reconciliation_checks.sql  # row counts, NULL checks, totals vs the CSV
│   ├── 03_normalise_tables.sql       # splitting into 4 linked tables
│   └── 04_analysis.sql               # the analysis
├── excel/
│   └── telecom_customer_churn.xlsx   # checks, formula analysis, pivot and heat map
├── powerbi/
│   └── easyfone_churn.pbix           # the dashboard
├── data/
│   ├── telecom_customer_churn.csv
│   ├── telecom_data_dictionary.csv
│   └── telecom_zipcode_population.csv
└── images/
    ├── powerbi_dashboard.png
    └── excel_heatmap.png
```

The dashboard isn't published online. To use the Internet Type filter, open `powerbi/easyfone_churn.pbix` in Power BI Desktop.

---

## What I used

- **SQL:** loading with proper data types, checking the load against the source, splitting into linked tables, JOINs, subqueries, CASE, and window functions (`SUM(COUNT(*)) OVER ()` for percent of total)
- **Excel:** COUNTIFS, SUMIFS and AVERAGEIFS, named ranges, XLOOKUP, PivotTable and PivotChart with a slicer, conditional formatting
- **Power BI:** DAX measures, calculated columns, a slicer, conditional formatting, and deciding what belongs on a single page

---

## About me

I'm Arpit Arora. My background is in commercial analysis, sales and consulting, and I'm now moving into data analytics. This project is part of that.

[LinkedIn](https://www.linkedin.com/in/arpitarora25) | [GitHub](https://github.com/arpitaroraac-hub) | [Email](mailto:arpitarora.ac@gmail.com)

*Dataset: Maven Analytics / Kaggle.*
