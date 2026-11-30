-- Easyfone churn analysis
-- sections 1-4 run on the flat churn table, 5-7 on the normalised tables (customers / services / billing / account)

-- 1) How many left? (churn rate)
Select customer_status, count(*) customers
from churn
group by customer_status;  -- Stayed 4720, Churned 1869, Joined 454

Select Count(*)
from churn
where customer_status = 'Churned';  #Write a query that counts the churned customers --1869 (count * because there could be null values that count(column) will not count)

SELECT COUNT(*), COUNT(internet_type) FROM churn; -- 7043 vs 5517, so count(column) skips the 1526 nulls. proved it

Select count(*)
from churn
where customer_status <> 'Joined'; #6589 --Write a query that counts the customers at the start.
-- joined customers came in during the quarter so they couldnt have churned yet, leaving them in makes churn look smaller than it is

Select Round(100 * Sum(customer_status='Churned')/ Sum(customer_status <> 'Joined'), 2) as churn_rate_pct
from churn; -- 28.37 this tells us that out of every 100 customers at the start of the quarter, #28.37 left before the end of the quarter
-- Sum(condition) works because mysql treats true as 1 and false as 0


-- 2) Customer profiling - who are the customers?
-- gender
Select gender,count(gender)
from churn
group by gender;  -- M 3555, F 3488 basically even

-- age summary
Select Min(age), Max(age), Round(Avg(age),2) as Avg_age
From churn
; -- 19, 80, 46.51

-- age groups
Select count(*) as customers,
	Case when age <30 then 'under 30'
		when age <50 then '30-49'
        when age <65 then '50-64'
        Else '65 and over'
	End as Age_group
from churn
group by Age_group
order by Min(age); -- 30-49 is the biggest group (~37%), only ~16% are 65+


-- 3) What do cx buy?
-- subquery in the select gives the total so I can get % of all customers

Select contract,
count(*) as customers,
	Round(100* count(*) / (select count(*) from churn),2) as pct_of_total
from churn
group by contract
order by customers DESC; -- month to month 51.26%, two year 26.74, one year 22.01

Select internet_type,
count(*) as customers,
	Round(100* count(*) / (select count(*) from churn),2) as internet_total
from churn
group by internet_type
order by customers DESC; -- fiber 43%, NULL = no internet (phone only) 21.67%

select offer,
count(*) as customers,
	Round(100*count(*)/(select count(*) from churn),2) as offers_total
from churn
group by offer
order by offer ASC; -- 55% took no offer. B and E most common


-- 4) what are the customers paying?

Select min(monthly_charge) as min_charge, max(monthly_charge) as max_charge, round(avg(monthly_charge),2) as avg_charge
from churn
; -- -10, 118.75, 63.60
-- negative monthly charge?? checking below

Select Count(monthly_charge)
from churn
where monthly_charge < 0; -- 120

Select customer_id, monthly_charge, tenure_in_months, total_charges, total_refunds
from churn
order by monthly_charge ASC LIMIT 10;
-- first thought was they overpaid last month and got a credit. but most have 0 refunds so that doesnt add up

Select count(*) as customers, round(avg(tenure_in_months),2) as avg_tenure, round(avg(total_charges),2) as avg_total_charges,
Case when monthly_charge < 0 then 'negative'
		Else 'normal'
	END as monthly_charges
from churn
group by monthly_charges;
-- negative ones look normal on tenure and total charges. no pattern I can find, keeping the rows and flagging it as unexplained


Select Sum(total_revenue), round(avg(total_revenue),2)
from churn;

Select customer_status, count(*) as customers, SUM(total_revenue) as sum_of_revenue, round(avg(total_revenue),2) as avg_revenue
from churn
group by customer_status; -- stayed bring ~82.5% of revenue

Select customer_status,count(*) as customers, round(avg(tenure_in_months),2) as avg_tenure, round(avg(monthly_charge),2) as avg_monthly_charge
from churn
group by customer_status;
-- churned pay MORE per month (73.35 vs 61.74) but stay less than half as long (17.98 vs 41.04 months). so we lose the higher paying ones


-- 5) After making relational DB - who leaves? (JOINs)
-- quick check the join works before using it
select a.customer_id, s.contract, a.customer_status
from account As a
Join services As s
	on a.customer_id = s.customer_id
LIMIT 10;

-- churn by contract
Select s.contract,
		Sum(a.customer_status='Churned') as churned,
        Sum(a.customer_status<>'Joined') as at_start,
        Round(100 * Sum(a.customer_status='Churned')
        / Sum(a.customer_status<>'Joined'),2) as churn_rate_pct
From account as a
join services as s
	on a.customer_id=s.customer_id
Group by s.contract
order by churn_rate_pct DESC; -- m2m 51.69, one year 10.88, two year 2.58. m2m is like 20x two year
-- but m2m customers are also newer, so is it the contract or just tenure? checking tenure next


-- 6) Tenure
-- where filter removes joined here so count(*) = customers at start
Select Round(100 * SUM(customer_status ='Churned')/Count(*),2) as churn_rate,
CASE WHEN tenure_in_months <= 12 then '0-12'
		When tenure_in_months <= 24 then '13-24'
        when tenure_in_months <= 48 then '25-48'
        when tenure_in_months <= 72 then '49-72'
        END AS tenure_bands
From account
where customer_status <>'Joined'
group by tenure_bands
order by tenure_bands ASC; -- 59.87 / 28.71 / 20.39 / 9.51 drops the longer they stay

-- contract x tenure together - holding tenure same, does contract still matter?
Select Round(100 * SUM(a.customer_status ='Churned')/Count(*),2) as churn_rate, s.contract,
CASE WHEN a.tenure_in_months <= 12 then '0-12'
		When a.tenure_in_months <= 24 then '13-24'
        when a.tenure_in_months <= 48 then '25-48'
        when a.tenure_in_months <= 72 then '49-72'
        END AS tenure_bands
From account as a
join services as s
on a.customer_id = s.customer_id
where customer_status <>'Joined'
group by s.contract, tenure_bands
order by s.contract,tenure_bands;
-- yes. m2m still 30% even at 49-72 months, worse than new one year customers (10.66). contract matters more than tenure
-- two year 0-12 and 13-24 = 0.00. thats 105 and 123 customers and not one left. once locked in they stay

-- internet type
Select Round(100 * Sum(a.customer_status='Churned')/Count(*),2) as churn_rate, s.internet_type
from account as a
join services as s
	on a.customer_id = s.customer_id
where a.customer_status<>'Joined'
group by s.internet_type
order by churn_rate DESC; -- fiber 42.13!! the most expensive product churns the most. NULL (no internet) 8.41


-- add ons - does having more support services keep people?
-- only internet customers can have these so filtering to them, otherwise no internet ppl all land in the 0 group and pull it down
-- (condition='Yes') gives 1 or 0 so adding them = how many add ons the customer has
Select (s.online_security='Yes') + (s.online_backup='Yes') + (s.device_protection_plan='Yes') + (s.premium_tech_support='Yes') as add_ons,
	count(*) as customers,
	Round(100 * Sum(a.customer_status='Churned')/Count(*),2) as churn_rate
from account as a
join services as s
	on a.customer_id = s.customer_id
where a.customer_status <> 'Joined'
	and s.internet_service = 'Yes'
group by add_ons
order by add_ons; -- 0: 63.5, 1: 41.6, 2: 24.3, 3: 12.5, 4: 5.3
-- every extra add on cuts churn a lot. this one the company can actually do something about (bundle / upsell)


-- offer - one of my hypotheses from earlier. does the offer someone took relate to churn?
Select s.offer,
	Round(100 * Sum(a.customer_status='Churned')/Count(*),2) as churn_rate
from account as a
join services as s
	on a.customer_id = s.customer_id
where a.customer_status <> 'Joined'
group by s.offer
order by churn_rate DESC; -- offer E 67.6 vs offer A 6.7 looks huge BUT

-- checking if offers just follow contract type (like tenure did)
Select s.offer, s.contract, count(*) as customers,
	Round(100 * Sum(a.customer_status='Churned')/Count(*),2) as churn_rate
from account as a
join services as s
	on a.customer_id = s.customer_id
where a.customer_status <> 'Joined'
group by s.offer, s.contract
order by s.offer, s.contract;
-- offer A is mostly two year customers, offer E is ~90% month to month. so mostly its the contract again
-- but inside month to month, offer E is still 74.6 vs 25-41 for the rest. so E is bad on its own too, maybe attracts deal hunters (hypothesis)


-- 7) Why did they leave? churned customers only
Select count(*) as customers,churn_category,
Round(100*count(*)/(select count(*) from account where customer_status='Churned'),2) as pct_of_churners
from account
where customer_status= 'Churned'
group by churn_category
order by customers DESC;

-- same thing but with a window function instead of the subquery
-- SUM(COUNT(*)) OVER () = total of all the groups, without collapsing the rows
Select churn_category,
	count(*) as customers,
    Sum(count(*)) Over() AS total_churners,
    Round(100*Count(*)/Sum(Count(*)) Over (),2) as pct_of_churners
from account
where customer_status='Churned'
group by churn_category
order by customers DESC; -- competitor 45, dissatisfaction 17.17, attitude 16.8, price 11.29, other 9.74

Select churn_reason, count(*) as customers,
	Sum(count(*)) over () as total_churners,
    Round(100*count(*)/Sum(count(*)) over(),2) as pct_of_churners
from account
where customer_status='Churned'
group by churn_reason
order by customers DESC LIMIT 10;
-- competitor devices 16.75, competitor offer 16.64, attitude of support person 11.77
-- competitors we cant control, but support attitude is fully on easyfone. fastest fix
