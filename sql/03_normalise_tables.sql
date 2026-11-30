-- 1) Customers table

drop table if exists customers;

Create table customers (
customer_id CHAR(10) PRIMARY KEY,
gender Varchar(10),
age INT,
married Varchar(3),
number_of_dependents INT,
city Varchar(60),
zip_code Char(5),
latitude DECIMAL(9,6),
longitude DECIMAL (9,6)
);

insert into customers
Select customer_id, gender, age, married, number_of_dependents, city, zip_code, latitude, longitude
from churn;

select count(*) from customers;
select count(distinct customer_id) from customers;
select * from customers LIMIT 5;

-- 2) billing table
 drop table if exists billing;
 
 create table billing (
 customer_id char(10) PRIMARY KEY,
 monthly_charge Decimal(8,2),
 total_charges Decimal(10,2),
 total_refunds Decimal(10,2),
 total_extra_data_charges Decimal(10,2),
 total_long_distance_charges Decimal(10,2),
 total_revenue Decimal(10,2),
 Foreign Key(customer_id) References customers(customer_id)
 );
 
insert into billing
select customer_id, monthly_charge, total_charges, total_refunds, total_extra_data_charges, total_long_distance_charges, total_revenue
from churn;

Select count(*) from billing;
select Sum(total_revenue) from billing;
Select * from billing LIMIT 5;

-- 3) Services table

DROP TABLE IF EXISTS services;

CREATE TABLE services (
  customer_id CHAR(10) PRIMARY KEY,
  phone_service VARCHAR(3),
  multiple_lines VARCHAR(10),
  avg_monthly_long_distance_charges DECIMAL(6,2),
  internet_service VARCHAR(3),
  internet_type VARCHAR(20),
  avg_monthly_gb_download INT,
  online_security VARCHAR(12),
  online_backup VARCHAR(12),
  device_protection_plan VARCHAR(12),
  premium_tech_support VARCHAR(12),
  streaming_tv VARCHAR(12),
  streaming_movies VARCHAR(12),
  streaming_music VARCHAR(12),
  unlimited_data VARCHAR(12),
  offer VARCHAR(20),
  contract VARCHAR(20),
  paperless_billing VARCHAR(3),
  payment_method VARCHAR(20),
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

INSERT INTO services
SELECT customer_id, phone_service, multiple_lines, avg_monthly_long_distance_charges,
       internet_service, internet_type, avg_monthly_gb_download, online_security,
       online_backup, device_protection_plan, premium_tech_support, streaming_tv,
       streaming_movies, streaming_music, unlimited_data, offer, contract,
       paperless_billing, payment_method
FROM churn;

Select count(*) from services;


-- 4) account table

drop table if exists account;

create table account(
customer_id char(10) Primary key,
tenure_in_months int,
number_of_referrals int,
customer_status varchar(10),
churn_category varchar(30),
churn_reason varchar(60),
foreign key(customer_id) REFERENCES customers(customer_id)
);

insert into account
select customer_id, tenure_in_months, number_of_referrals, customer_status, churn_category, churn_reason
from churn;

select count(*) from account;
select customer_status, count(*) from account group by customer_status;
 
 