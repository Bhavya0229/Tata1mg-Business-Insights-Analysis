/* =====================================================================
   TATA 1MG BUSINESS INSIGHTS - SQL ANALYSIS (SQL Server / T-SQL)
   =====================================================================
   Author   : Bhavya Garg
   Database : tata1mg_db (simulated data, 1 Jan 2025 - 31 Oct 2026, 9 tables)
   Scenario : Business requests adapted from the "Tata 1mg SQL Project" by
              Ayushi Jain (@analyticswithayushi). The data is simulated and
              this project is not affiliated with Tata 1mg.
   How to run: build the database first (tata1mg_db_sqlserver.sql), then run
               this script from top to bottom or one block at a time.

   CONTENTS
     Section 0  Data checks (row counts, date ranges, statuses, NULLs, duplicates)
     Q1   Last month at a glance                  (Neha Kapoor)
     Q2   Where our orders come from              (Rahul Mehta)
     Q3   The 60-minute promise                   (Vikram Rao)
     Q4   Fever & Cold: national or regional?     (Sneha Iyer)
     Q5   Tracking the fever-test surge           (Dr. Arjun Malhotra)
     Q6   What ran out, and where                 (Karan Sethi)
     Q7   Top phlebotomists by city               (Pooja Nair)
     Q8   Savings from generics                   (Kabir Desai)
     Q9   Pune express delivery by hour           (extension E1)
     Q10  Channels with the biggest baskets       (extension E2)
     Q11  Where lab collections go wrong          (extension E3)
     Q12  The win-back list                       (extension E4)
     Q13  Do COD orders get cancelled more?       (extension E5)

   CONVENTIONS USED THROUGHOUT
     - Revenue = order_value of orders with order_status = 'Delivered'.
     - The city of an order is the customer's city (orders > customers > cities).
     - The city of a lab booking is the phlebotomist's city.
     - Month filters use: date >= first day of the month AND date < first day
       of the next month, so the last day's time-of-day rows are included.
   ===================================================================== */

use tata1mg_db;


/* =====================================================================
   SECTION 0 - DATA CHECKS
   ===================================================================== */

-- ---------------------------------------------------------------------
-- 0.1 Row counts for all nine tables
-- Expected: customers 5000, cities 15, products 116, orders 29998,
--           order_items 64736, lab_tests 20, phlebotomists 63,
--           lab_bookings 11565, consultations 6000
-- ---------------------------------------------------------------------
select 'customers' as table_name, COUNT(*) as row_count
from customers

UNION ALL

select 'cities', COUNT(*)
from cities

UNION ALL

select 'products', COUNT(*)
from products

UNION ALL

select 'orders', COUNT(*)
from orders

UNION ALL

select 'order_items', COUNT(*)
from order_items

UNION ALL

select 'lab_tests', COUNT(*)
from lab_tests

UNION ALL

select 'phlebotomists', COUNT(*)
from phlebotomists

UNION ALL

select 'lab_bookings', COUNT(*)
from lab_bookings

UNION ALL

select 'consultations', COUNT(*)
from consultations;


-- ---------------------------------------------------------------------
-- 0.2 Date range of the three activity tables
-- Output columns: table_name, earliest_date, latest_date
-- Result: all three tables run from 1 Jan 2025 to 31 Oct 2026.
-- ---------------------------------------------------------------------
select 'orders' as table_name,
       MIN(order_datetime) as earliest_date,
       MAX(order_datetime) as latest_date
from orders

UNION ALL

select 'lab_bookings',
       MIN(booking_datetime),
       MAX(booking_datetime)
from lab_bookings

UNION ALL

select 'consultations',
       MIN(consult_datetime),
       MAX(consult_datetime)
from consultations;


-- ---------------------------------------------------------------------
-- 0.3 Status values and how many rows have each
-- Columns checked: orders.order_status, order_items.item_status,
--                  lab_bookings.collection_status, consultations.consult_status
-- Output columns: column_name, status_value, row_count
-- ---------------------------------------------------------------------
select 'order_status' as column_name,
       order_status as status_value,
       COUNT(*) as row_count
from orders
group by order_status

UNION ALL

select 'item_status',
       item_status,
       COUNT(*)
from order_items
group by item_status

UNION ALL

select 'collection_status',
       collection_status,
       COUNT(*)
from lab_bookings
group by collection_status

UNION ALL

select 'consult_status',
       consult_status,
       COUNT(*)
from consultations
group by consult_status;


-- ---------------------------------------------------------------------
-- 0.4 Empty delivered_datetime by order status
-- Result: Delivered and Returned orders all have a delivered time;
--         Cancelled orders have none (expected, they were never delivered).
-- ---------------------------------------------------------------------
select order_status,
       COUNT(*) as Total_orders,
       SUM(case when delivered_datetime is null then 1 else 0 end) as null_delivered_time
from orders
group by order_status;


-- ---------------------------------------------------------------------
-- 0.5 Duplicate ID checks (customers, orders, order_items)
-- Each query returns only IDs that appear more than once.
-- Result: no rows returned for any of the three = no duplicates (pass).
-- ---------------------------------------------------------------------
select customer_id,
       COUNT(customer_id) as Total_customers
from customers
group by customer_id
having COUNT(customer_id) > 1;

select order_id,
       COUNT(order_id) as Total_orders
from orders
group by order_id
having COUNT(order_id) > 1;

select order_item_id,
       COUNT(order_item_id) as Total_order_items
from order_items
group by order_item_id
having COUNT(order_item_id) > 1;


/* =====================================================================
   Q1 - LAST MONTH AT A GLANCE
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Neha Kapoor (Analytics Manager)
-- Question   : For October 2026, how many orders were placed, how many were
--              delivered, what was the revenue and the average order value?
-- Approach   : Conditional SUM(CASE ...) so one query gives the total and
--              the delivered figures together. AOV = revenue / delivered orders.
-- Assumption : Revenue counts Delivered orders only.
-- Result     : 1800 orders | 1658 delivered | revenue 1,897,452.05 | AOV 1,144.42
-- ---------------------------------------------------------------------
select COUNT(order_id) as total_orders,
       SUM(case when order_status = 'Delivered' then 1 else 0 end) as delivered_orders,
       SUM(case when order_status = 'Delivered' then order_value else 0 end) as revenue,
       ROUND(SUM(case when order_status = 'Delivered' then order_value else 0 end)/
             SUM(case when order_status = 'Delivered' then 1 else 0 end),2) as aov
from orders
WHERE order_datetime >= '2026-10-01'
  AND order_datetime <  '2026-11-01';


/* =====================================================================
   Q2 - WHERE OUR ORDERS COME FROM
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Rahul Mehta (Head of Pharmacy Operations)
-- Question   : Which are the top 10 cities by number of orders, and what is
--              each city's % share of all orders?
-- Approach   : orders > customers > cities (an order's city is its customer's
--              city). The share divides by the total order count (subquery).
-- Assumption : All orders are counted, including cancelled and returned,
--              because the request is about order volume.
-- Result     : Delhi 5,022 (16.74%), Bengaluru 4,501 (15.00%), Mumbai 3,929
--              (13.10%); the top 10 cities together are 87.35% of all orders.
-- ---------------------------------------------------------------------
select top 10
       c.city_name,
       COUNT(o.order_id) as Total_orders,
       concat(cast(COUNT(o.order_id) * 100.0/(select COUNT(*) from orders) as decimal(5,2)),'%') as pct_share
from cities c
inner join customers cus
        on cus.city_id = c.city_id
inner join orders o
        on o.customer_id = cus.customer_id
group by c.city_name
order by Total_orders desc;


/* =====================================================================
   Q3 - THE 60-MINUTE PROMISE
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Vikram Rao (Head of Express Delivery)
-- Question   : For each express city, what % of express orders were delivered
--              after 60 minutes? Is the problem everywhere or in one city?
-- Approach   : Built in four steps (1-3 are building blocks, step 4 is the
--              final report).
-- Assumption : Delivered express orders only (Returned orders excluded);
--              "late" means more than 60 minutes from order to delivery.
-- Result     : Pune is the outlier at 28.77% (202 of 702 orders); every other
--              express city is between about 6% and 8%.
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q3 (optional)
select * from orders;
select * from cities;
select * from customers;

-- Step 1: Inspect individual Express delivery durations
select c.city_name,
       o.order_id,
       o.order_datetime,
       o.delivered_datetime,
       DATEDIFF(MINUTE,o.order_datetime,o.delivered_datetime) as delivery_minutes
from orders o
inner join customers cus
        on cus.customer_id = o.customer_id
inner join cities c
        on c.city_id = cus.city_id
where delivery_type = 'Express'
and order_status = 'Delivered' and delivered_datetime is not null
and DATEDIFF(MINUTE,o.order_datetime,o.delivered_datetime) > 60;

-- Step 2: Identify Express orders delayed beyond 60 minutes
select c.city_name,
       COUNT(o.order_id) as delayed_orders
from orders o
inner join customers cus
        on cus.customer_id = o.customer_id
inner join cities c
        on c.city_id = cus.city_id
where delivery_type = 'Express'
and order_status = 'Delivered' and delivered_datetime is not null
and DATEDIFF(MINUTE,o.order_datetime,o.delivered_datetime) > 60
group by c.city_name;

-- Step 3: Count total eligible Express orders by city
select c.city_name,
       COUNT(o.order_id) as total_express_orders
from orders o
inner join customers cus
        on cus.customer_id = o.customer_id
inner join cities c
        on c.city_id = cus.city_id
where delivery_type = 'Express'
and order_status = 'Delivered' and delivered_datetime is not null
group by c.city_name;

-- Step 4 (FINAL): Delayed delivery percentage by city
WITH DelayedOrders AS
(
    -- express orders delivered after 60 minutes, per city
    select c.city_name,
           COUNT(o.order_id) as delayed_orders
    from orders o
    inner join customers cus
            on cus.customer_id = o.customer_id
    inner join cities c
            on c.city_id = cus.city_id
    where delivery_type = 'Express'
    and order_status = 'Delivered' and delivered_datetime is not null
    and DATEDIFF(MINUTE,o.order_datetime,o.delivered_datetime) > 60
    group by c.city_name
),
TotalExpressOrders AS
(
    -- all eligible express orders, per city
    select c.city_name,
           COUNT(o.order_id) as total_express_orders
    from orders o
    inner join customers cus
            on cus.customer_id = o.customer_id
    inner join cities c
            on c.city_id = cus.city_id
    where delivery_type = 'Express'
    and order_status = 'Delivered' and delivered_datetime is not null
    group by c.city_name
)
select d.city_name,
       delayed_orders,
       total_express_orders,
       cast(d.delayed_orders * 100.0/t.total_express_orders as decimal(5,2)) as delayed_percentage
from DelayedOrders d
inner join TotalExpressOrders t
        on t.city_name = d.city_name
order by delayed_percentage desc;


/* =====================================================================
   Q4 - FEVER & COLD: NATIONAL SPIKE OR REGIONAL?
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Sneha Iyer (Category Manager, Fever & Cold)
-- Question   : Compare Fever & Cold sales in Sep-Oct 2026 with Sep-Oct 2025
--              by region, with year-over-year growth. Was the flu-season jump
--              across the whole country or only in some regions?
-- Approach   : Sales = quantity * unit_price on fulfilled items of delivered
--              orders in the Fever & Cold category. Region comes from the
--              customer's city. Both years are summed side by side with
--              SUM(CASE ...) so growth can be calculated in one query.
-- Assumption : Sales = fulfilled items on delivered orders; the category name
--              is exactly 'Fever & Cold'.
-- Result     : National growth about 58.48% (106,103.13 to 168,150.86).
--              North grew most (98.46%); South 29.88%, West 44.06%,
--              East 24.47%, Central 46.45%.
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q4 (optional)
select * from products;
select * from order_items;
select * from orders;
select * from cities;

-- Check the exact category names and product counts
select category,
       COUNT(product_id) as products
from products
group by category;

-- Sep-Oct 2026 Fever & Cold sales by region (region rows add up to 168,150.86)
select c.region,
       SUM(oi.quantity * oi.unit_price) as sales_2026
from orders o
inner join order_items oi
        on oi.order_id = o.order_id
inner join products p
        on p.product_id = oi.product_id
inner join customers cus
        on cus.customer_id = o.customer_id
inner join cities c
        on c.city_id = cus.city_id
where oi.item_status = 'Fulfilled' and
o.order_status = 'Delivered' and
o.order_datetime >= '2026-09-01' and
o.order_datetime < '2026-11-01'
and p.category = 'Fever & Cold'
group by c.region
order by sales_2026 desc;

-- The same total for Sep-Oct 2025 (106,103.13)
select SUM(oi.quantity * oi.unit_price) as sales_2025
from orders o
inner join order_items oi
        on oi.order_id = o.order_id
inner join products p
        on p.product_id = oi.product_id
where oi.item_status = 'Fulfilled' and
o.order_status = 'Delivered' and
o.order_datetime >= '2025-09-01' and
o.order_datetime < '2025-11-01'
and p.category = 'Fever & Cold';

-- FINAL: both years side by side with year-over-year growth by region
WITH sales_by_region as
(
    select c.region,
           SUM(case when o.order_datetime >= '2025-09-01' and o.order_datetime < '2025-11-01' then
               oi.quantity * oi.unit_price else 0 end) as sales_2025,
           SUM(case when o.order_datetime >= '2026-09-01' and o.order_datetime < '2026-11-01' then
               oi.quantity * oi.unit_price else 0 end) as sales_2026
    from orders o
    inner join order_items oi
            on oi.order_id = o.order_id
    inner join products p
            on p.product_id = oi.product_id
    inner join customers cus
            on cus.customer_id = o.customer_id
    inner join cities c
            on c.city_id = cus.city_id
    where oi.item_status = 'Fulfilled' and
    o.order_status = 'Delivered' and
    (
        (o.order_datetime >= '2025-09-01' and
        o.order_datetime < '2025-11-01')
        or
        (o.order_datetime >= '2026-09-01' and
        o.order_datetime < '2026-11-01')
    )
    and p.category = 'Fever & Cold'
    group by c.region
)
select region,
       sales_2025,
       sales_2026,
       cast((sales_2026 - sales_2025) * 100.0/nullif(sales_2025,0) as decimal(5,2)) as yoy_growth_pct
from sales_by_region
order by yoy_growth_pct desc;


/* =====================================================================
   Q5 - TRACKING THE FEVER-TEST SURGE
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Dr. Arjun Malhotra (Head of Diagnostics)
-- Question   : Track fever-panel bookings per city, week by week, from
--              August 2026, and flag weeks where bookings grew by more
--              than 50% over the previous week.
-- Approach   : Weekly counts per city (ISO week), previous week via LAG(),
--              growth %, then a filter for the surge rule.
-- Assumption : "Fever panel" = the 5 tests in that category. ISO weeks start
--              on Monday; the first and last weeks are partial. All booking
--              statuses are counted (demand). A surge = at least 15 bookings
--              and growth above 50%. LAG compares with the previous row, so
--              a city with a week of no bookings is compared with its last
--              earlier week.
-- Result     : 5 surge rows in 3 cities: Delhi week 38; Jaipur weeks 39 and 40;
--              Lucknow weeks 40 and 41.
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q5 (optional)
select * from lab_bookings;
select * from lab_tests;
select * from phlebotomists;
select * from cities;

-- Find the fever-panel tests (5 tests)
select test_id,
       test_name
from lab_tests
where test_category = 'Fever Panel'
order by test_id;

-- FINAL: weekly fever-panel bookings per city since Aug 2026, with surge weeks
WITH weekly_bookings as (
    -- bookings per city per ISO week
    select c.city_name,
           COUNT(lb.booking_id) as total_fever_bookings,
           DATEPART(ISO_WEEK,lb.booking_datetime) as week_no
    from lab_bookings lb
    inner join lab_tests lt
            on lt.test_id = lb.test_id
    inner join phlebotomists p
            on p.phlebotomist_id = lb.phlebotomist_id
    inner join cities c
            on c.city_id = p.city_id
    where lt.test_category = 'Fever Panel'
    and lb.booking_datetime >= '2026-08-01'
    group by c.city_id,c.city_name,DATEPART(ISO_WEEK,lb.booking_datetime)
),
with_prev as
(
    -- add the previous week's bookings for the same city
    select city_name,
           week_no,
           total_fever_bookings,
           LAG(total_fever_bookings) OVER (PARTITION BY city_name ORDER BY week_no) as prev_week_bookings
    from weekly_bookings
),
with_growth AS
(
    -- week-over-week growth in percent
    select city_name,
           week_no,
           total_fever_bookings,
           prev_week_bookings,
           cast((total_fever_bookings - prev_week_bookings) * 100.0 /nullif(prev_week_bookings,0) as decimal(10,2))
           as growth_pct
    from with_prev
)
select city_name,
       week_no,
       total_fever_bookings,
       prev_week_bookings,
       growth_pct,
       case
         when total_fever_bookings >= 15 and growth_pct > 50
         then 'Surge' else '-' end as surge_flag
from with_growth
where total_fever_bookings >= 15 and growth_pct > 50
order by city_name,week_no;


/* =====================================================================
   Q6 - WHAT RAN OUT, AND WHERE
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Karan Sethi (Head of Supply Chain)
-- Question   : For Sep-Oct 2026, which Fever & Cold products were marked
--              Out of Stock, with orders affected and units lost, by city?
--              Show only city and product combinations with 5 or more
--              orders affected.
-- Approach   : Group by city and product. Orders affected uses
--              COUNT(DISTINCT order_id) so an order with several
--              out-of-stock items counts once. The "5 or more" rule goes in
--              HAVING because the count exists only after grouping.
-- Assumption : No order_status filter (an order can be delivered while one
--              item in it was out of stock).
-- Result     : 6 rows, from 2 cities (Delhi and Gurugram).
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q6 (optional)
select * from orders;
select * from order_items;
select * from products;

-- FINAL: Fever & Cold out-of-stock items by city and product, Sep-Oct 2026
select c.city_name,
       p.product_name,
       COUNT(*) as oos_items,
       COUNT(DISTINCT o.order_id) as orders_affected,
       SUM(oi.quantity) as units_lost
from products p
inner join order_items oi
        on oi.product_id = p.product_id
inner join orders o
        on o.order_id = oi.order_id
inner join customers cus
        on cus.customer_id = o.customer_id
inner join cities c
        on c.city_id = cus.city_id
where p.category = 'Fever & Cold'
and o.order_datetime >= '2026-09-01' and o.order_datetime < '2026-11-01'
and oi.item_status = 'Out of Stock'
group by c.city_name,p.product_name
having COUNT(DISTINCT o.order_id) >= 5
order by orders_affected desc;


/* =====================================================================
   Q7 - TOP PHLEBOTOMISTS BY CITY
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Pooja Nair (Phlebotomy Manager)
-- Question   : Rank phlebotomists in each city by completed collections and
--              return the top 3, including ties.
-- Approach   : Count Collected bookings per phlebotomist, rank within each
--              city with DENSE_RANK() (so tied phlebotomists share a rank and
--              no rank is skipped), then keep ranks 1 to 3.
-- Assumption : "Completed" = collection_status 'Collected'.
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q7 (optional)
select * from phlebotomists;
select * from cities;
select * from lab_bookings;

-- FINAL: top 3 phlebotomists per city by completed collections
WITH PhlebotomistRanking as
(
    select c.city_name,
           ph.phlebotomist_id,
           ph.phlebotomist_name,
           COUNT(lb.booking_id) as completed_collections,
           DENSE_RANK() over (PARTITION BY c.city_name order by COUNT(lb.booking_id) desc) as city_rank
    from lab_bookings lb
    inner join phlebotomists ph
            on ph.phlebotomist_id = lb.phlebotomist_id
    inner join cities c
            on c.city_id = ph.city_id
    where lb.collection_status = 'Collected'
    group by c.city_name,ph.phlebotomist_id,ph.phlebotomist_name
)
select *
from PhlebotomistRanking
where city_rank <= 3
order by city_name,city_rank;


/* =====================================================================
   Q8 - SAVINGS FROM GENERICS
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Kabir Desai (Head of Marketing)
-- Question   : For a "Save with generics" campaign: by category, how many
--              items were switched to a cheaper generic, what % were
--              switched, and what are the total customer savings?
-- Approach   : substituted_from_product_id holds the original branded product,
--              so COUNT(substituted_from_product_id) counts switched items
--              (COUNT skips NULLs). order_items joins to products twice
--              (original product and generic product) to get the savings.
-- Assumption : Fulfilled items only. Savings use the MRP difference:
--              (original.mrp - generic.mrp) * quantity. The savings queries
--              use INNER JOINs, so categories with no switches do not appear.
-- Result     : 63,863 fulfilled items overall, 6,593 switched (10.32%).
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q8 (optional)
select * from order_items;
select * from products;

-- Items, switched items and % switched by category
select p.category,
       COUNT(order_item_id) as total_items,
       COUNT(substituted_from_product_id) as switched_items,
       CAST(COUNT(substituted_from_product_id) * 100.0/COUNT(order_item_id) as decimal(10,2)) as switched_pct
from order_items oi
inner join products p
        on p.product_id = oi.product_id
where item_status = 'Fulfilled'
group by p.category
order by switched_pct desc;

-- Original vs substituted product details and savings per record (6,593 records)
select oi.order_item_id,
       oi.quantity,
       original.product_name,
       original.mrp,
       generic.product_name,
       generic.mrp,
       (original.mrp - generic.mrp) * oi.quantity as customer_savings
from order_items oi
inner join products original
        on original.product_id = oi.substituted_from_product_id
inner join products generic
        on generic.product_id = oi.product_id
where oi.item_status = 'Fulfilled'
and oi.substituted_from_product_id is not null;

-- FINAL: total customer savings from generic substitutions by category
select generic.category,
       SUM((original.mrp - generic.mrp) * oi.quantity) as total_customer_savings
from order_items oi
inner join products original
        on original.product_id = oi.substituted_from_product_id
inner join products generic
        on generic.product_id = oi.product_id
where oi.item_status = 'Fulfilled'
and oi.substituted_from_product_id is not null
group by generic.category
order by total_customer_savings desc;


/* =====================================================================
   Q9 (EXTENSION E1) - PUNE EXPRESS DELIVERY BY HOUR
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Vikram Rao (Head of Express Delivery), follow-up to Q3
-- Question   : In Pune, which hour of the day has the highest average
--              delivery time for express orders?
-- Approach   : Group by the hour the order was placed. Delivery time is
--              measured in seconds and divided by 60.0 so the average keeps
--              its decimals. Hours with few orders are excluded (HAVING).
-- Assumption : Delivered express orders in Pune only; the hour is the hour of
--              order_datetime; hours with fewer than 20 orders are excluded
--              because their averages are unreliable.
-- Result     : 702 Pune express delivered orders. Slowest hours are the
--              evening block (hours 18 to 21), for example hour 21: 58.50
--              minutes on 46 orders.
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q9 (optional)
select * from orders;
select * from cities;
select * from customers;

-- Count the Pune express delivered orders (702)
select COUNT(o.order_id) as pune_express_delivered
from orders o
inner join customers cus
        on cus.customer_id = o.customer_id
inner join cities c
        on c.city_id = cus.city_id
where c.city_name = 'Pune'
and o.order_status = 'Delivered'
and o.delivery_type = 'Express';

-- FINAL: average delivery time by hour of day
select DATEPART(HOUR,o.order_datetime) as order_hour,
       COUNT(o.order_id) as pune_express_delivered,
       CAST(AVG(DATEDIFF(SECOND, o.order_datetime, o.delivered_datetime) / 60.0) AS DECIMAL(10,2)) AS avg_minutes
from orders o
inner join customers cus
        on cus.customer_id = o.customer_id
inner join cities c
        on c.city_id = cus.city_id
where c.city_name = 'Pune'
and o.order_status = 'Delivered'
and o.delivery_type = 'Express'
group by DATEPART(HOUR,o.order_datetime)
having COUNT(*) >= 20
order by avg_minutes desc;


/* =====================================================================
   Q10 (EXTENSION E2) - CHANNELS WITH THE BIGGEST BASKETS
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Head of Marketing
-- Question   : Which acquisition channel brings customers with the highest
--              average order value (AOV)?
-- Approach   : Join customers to their delivered orders and group by channel.
--              Customer and order counts are shown beside AOV so a small
--              channel cannot mislead. DISTINCT counts each customer once.
-- Assumption : Delivered orders only.
-- Result     : Corporate has the highest AOV (1,212.61 on 2,751 orders).
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q10 (optional)
select * from customers;
select * from orders;

-- FINAL: customers, delivered orders and AOV by acquisition channel
-- (Note: this query returns AOV by channel, highest first, not just the
--  number of customers per channel.)
select cus.acquisition_channel,
       COUNT(distinct cus.customer_id) as Total_acquired_customers,
       COUNT(o.order_id) as Delivered_orders,
       CAST(SUM(o.order_value) * 1.0 /COUNT(o.order_id) as decimal(10,2)) as Avg_delivered_order_value
from customers cus
inner join orders o
        on o.customer_id = cus.customer_id
where o.order_status = 'Delivered'
group by cus.acquisition_channel
order by Avg_delivered_order_value desc;


/* =====================================================================
   Q11 (EXTENSION E3) - WHERE LAB COLLECTIONS GO WRONG
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Dr. Arjun Malhotra (Head of Diagnostics)
-- Question   : Which lab tests have the highest share of Missed or
--              Rescheduled collections?
-- Approach   : Problem share = (Missed + Rescheduled) / all bookings.
--              First the overall baseline, then the same measure per test.
-- Assumption : Whole dataset; all bookings are the denominator.
-- Result     : Overall 11,565 bookings, 718 Missed, 690 Rescheduled = 12.17%.
--              By test the share ranges from about 9.17% to 16.27%
--              (Malaria Antigen is highest on rate; Complete Blood Count
--              loses the most bookings).
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q11 (optional)
select * from lab_bookings;
select * from lab_tests;

-- Overall baseline: total bookings, Missed, Rescheduled and problem % (12.17%)
WITH counts as
(
    select COUNT(*) as total_bookings,
           SUM(case when collection_status = 'Missed' then 1 else 0 end) as missed,
           SUM(case when collection_status = 'Rescheduled' then 1 else 0 end) as rescheduled
    from lab_bookings
)
select total_bookings,
       missed,
       rescheduled,
       cast((missed+rescheduled) * 100.0/total_bookings as decimal(10,2)) as problem_pct
from counts;

-- FINAL: problem bookings and problem % by lab test (sorted by volume lost)
WITH counts as
(
    select lt.test_id,
           lt.test_name,
           lt.test_category,
           COUNT(lb.booking_id) as bookings,
           SUM(case when lb.collection_status in ('Missed','Rescheduled') THEN 1 ELSE 0 END) as problem_bookings
    from lab_bookings lb
    inner join lab_tests lt
            on lt.test_id = lb.test_id
    group by lt.test_id,lt.test_name,lt.test_category
)
select test_id,
       test_name,
       test_category,
       bookings,
       problem_bookings,
       cast(problem_bookings * 100.0/bookings as decimal(10,2)) as problem_pct
from counts
order by problem_bookings desc;


/* =====================================================================
   Q12 (EXTENSION E4) - THE WIN-BACK LIST
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Kabir Desai (Head of Marketing)
-- Question   : Which customers bought Diabetes medicines 3 or more times
--              but ordered nothing in October 2026? (Refill-reminder
--              campaign: regular buyers who have gone quiet.)
-- Approach   : (A) regular Diabetes buyers = 3 or more distinct delivered
--              orders with a fulfilled Diabetes item, (B) customers who
--              ordered in October 2026, then A minus B using NOT EXISTS.
-- Assumption : "Bought" = fulfilled Diabetes item on a delivered order;
--              "3 times" = 3 distinct orders; "ordered nothing" = no order of
--              any status placed in October 2026.
-- Result     : 2,965 customers with at least one Diabetes purchase; 1,008
--              regular buyers; 1,385 customers ordered in October;
--              503 regular buyers did not order in October (the win-back list).
-- ---------------------------------------------------------------------

-- Exploration: quick look at the tables used in Q12 (optional)
select * from products;
select * from orders;
select * from order_items;

-- Step 1: Diabetes purchases per customer (2,965 customers)
select o.customer_id,
       COUNT(distinct o.order_id) as diabetes_orders
from products p
inner join order_items oi
        on oi.product_id = p.product_id
inner join orders o
        on o.order_id = oi.order_id
where p.category = 'Diabetes'
and oi.item_status = 'Fulfilled'
and o.order_status = 'Delivered'
group by o.customer_id;

-- Step 2: keep only the regular buyers, 3 or more purchases (1,008 customers)
select o.customer_id,
       COUNT(distinct o.order_id) as diabetes_orders
from products p
inner join order_items oi
        on oi.product_id = p.product_id
inner join orders o
        on o.order_id = oi.order_id
where p.category = 'Diabetes'
and oi.item_status = 'Fulfilled'
and o.order_status = 'Delivered'
group by o.customer_id
having COUNT(distinct o.order_id) >= 3;

-- Step 3: the customers who ordered in October 2026 (1,385 customers)
select customer_id,
       COUNT(distinct order_id) as october_orders
from orders
where order_datetime >= '2026-10-01' and
order_datetime < '2026-11-01'
group by customer_id;

-- FINAL: regular Diabetes buyers who ordered nothing in October 2026 (503)
WITH regular_buyers AS
(
    select o.customer_id,
           COUNT(distinct o.order_id) as diabetes_orders
    from products p
    inner join order_items oi
            on oi.product_id = p.product_id
    inner join orders o
            on o.order_id = oi.order_id
    where p.category = 'Diabetes'
    and oi.item_status = 'Fulfilled'
    and o.order_status = 'Delivered'
    group by o.customer_id
    having COUNT(distinct o.order_id) >= 3
)
select r.customer_id,
       r.diabetes_orders
from regular_buyers r
where not exists (
    -- no order by this customer in October 2026
    select *
    from orders o2
    where o2.customer_id = r.customer_id
    and o2.order_datetime >= '2026-10-01' and
    o2.order_datetime < '2026-11-01'
);


/* =====================================================================
   Q13 (EXTENSION E5) - DO COD ORDERS GET CANCELLED MORE?
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Requested by: Finance team
-- Question   : Are cash on delivery (COD) orders cancelled more often than
--              UPI or card orders?
-- Approach   : Compare cancellation RATES (cancelled / all orders per
--              payment mode), not counts, because UPI has far more orders.
-- Assumption : All orders in the dataset; the rate is cancelled orders
--              divided by all orders for that payment mode.
-- Result     : Wallet 5.22%, COD 4.62%, Card 4.56%, UPI 4.25%. COD is slightly
--              above UPI and Card, but the gaps are small.
-- ---------------------------------------------------------------------

-- Exploration: quick look at the orders table (optional)
select * from orders;

-- Step 1: each payment_mode with its number of orders (COD 5,991; UPI 16,468 is highest)
select payment_mode,
       COUNT(order_id) as Total_orders
from orders
group by payment_mode
order by Total_orders desc;

-- Step 2: cancelled orders per mode, one column per mode
-- (COD 277 cancelled, UPI 700 cancelled). Counts only, no rates:
-- the WHERE keeps cancelled orders only, so the totals are lost.
select
       SUM(case when payment_mode = 'Card' then 1 else 0 end) as Card_payments,
       SUM(case when payment_mode = 'COD' then 1 else 0 end) as COD_payments,
       SUM(case when payment_mode = 'UPI' then 1 else 0 end) as UPI_payments,
       SUM(case when payment_mode = 'Wallet' then 1 else 0 end) as Wallet_payments
from orders
where order_status = 'Cancelled';

-- FINAL: cancellation rate by payment mode
select payment_mode,
       COUNT(*) as Total_orders,
       SUM(case when order_status = 'Cancelled' then 1 else 0 end) as cancelled_orders,
       CAST(SUM(case when order_status = 'Cancelled' then 1 else 0 end) * 100.0/COUNT(*) as decimal(10,2)) as cancel_pct
from orders
group by payment_mode
order by cancel_pct desc;
