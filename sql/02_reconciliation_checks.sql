-- 1. Row counts
SELECT COUNT(*) FROM churn;                              -- 7043
SELECT COUNT(DISTINCT customer_id) FROM churn;           -- 7043 (no duplicates)
SELECT COUNT(*) FROM zip_raw;                            -- 1671

-- 2. Blanks and the word 'None'
SELECT COUNT(*) FROM churn WHERE offer = 'None';         -- 3877 (real text)
SELECT COUNT(*) FROM churn WHERE offer = '';             -- 0
SELECT COUNT(*) FROM churn WHERE internet_type IS NULL;  -- 1526 (true blanks are NULL)

-- 3. Control totals against the source CSV
SELECT
  SUM(age)              AS age_sum,       -- 327568
  SUM(tenure_in_months) AS tenure_sum,    -- 228100
  SUM(monthly_charge)   AS monthly_sum,   -- 447907.55
  SUM(total_charges)    AS charges_sum,   -- 16060725.24
  SUM(total_revenue)    AS revenue_sum,   -- 21371131.69
  SUM(total_refunds)    AS refunds_sum    -- 13819.65
FROM churn;

-- 4. Categories and zip codes
SELECT contract, COUNT(*) FROM churn GROUP BY contract;  -- Month-to-Month 3610, Two Year 1883, One Year 1550
SELECT COUNT(DISTINCT zip_code) FROM churn;              -- 1626
SELECT SUM(CAST(population AS UNSIGNED)) FROM zip_raw;   -- 33881838

-- 5. Spot-check three rows against the CSV
SELECT customer_id, city, tenure_in_months, monthly_charge, total_revenue, customer_status
FROM churn
WHERE customer_id IN ('0002-ORFBO', '6813-GZQCG', '9995-HOTOH');
-- Frazier Park 9 65.60 974.81 Stayed | Milford 45 24.65 2861.95 Stayed | Sierra City 63 59.00 3707.60 Stayed

SELECT COUNT(*) FROM churn WHERE internet_type IS NULL;   -- 1526






