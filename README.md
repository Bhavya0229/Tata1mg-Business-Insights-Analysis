# Tata1mg-Business-Insights-Analysis
SQL Server data analytics project exploring e-commerce, pharmacy, and healthcare operations using simulated data.

## Project Overview

This is an independent, simulated business analytics project inspired by an online pharmacy and healthcare platform.

The project focuses on analysing pharmacy operations, customer behaviour, sales performance, Express deliveries, diagnostic services, and generic medicine adoption using SQL Server.

The analysis addresses 13 business requirements covering different business areas. SQL queries were developed to investigate these requirements, extract meaningful insights, and provide data-driven business recommendations.

**Disclaimer:** This is an independent portfolio project using simulated data. It is not affiliated with Tata 1mg and does not use its actual internal business data.

## Tools & Technologies

- **SQL Server:** Data analysis, querying, joins, aggregations, CTEs and window functions.
- **GitHub:** Project documentation and version control.

## Database Overview

The simulated database contains nine relational tables:

1. `customers`
2. `cities`
3. `products`
4. `orders`
5. `order_items`
6. `lab_tests`
7. `phlebotomists`
8. `lab_bookings`
9. `consultations`

**Dataset period:** 1 January 2025 – 31 October 2026.

## Business Analysis

The project covers the following 13 business requirements:

| ID | Business Requirement |
|---|---|
| BR-01 | October 2026 Business Snapshot |
| BR-02 | City-wise Order Distribution |
| BR-03 | Express Delivery – 60-Minute Promise |
| BR-04 | Fever & Cold Seasonal Sales Growth |
| BR-05 | Weekly Fever Panel Booking Surge |
| BR-06 | Fever & Cold Product Stock-out Analysis |
| BR-07 | Phlebotomist Performance Ranking |
| BR-08 | Generic Medicine Adoption & Customer Savings |
| BR-09 | Hourly Express Delivery Analysis in Pune |
| BR-10 | Average Order Value by Acquisition Channel |
| BR-11 | Missed & Rescheduled Lab Collections |
| BR-12 | Repeat Diabetes Customers with No October Orders |
| BR-13 | Cancellation Rate by Payment Method |

## Key Findings

- **Business Performance:** October 2026 recorded 1,800 orders, with delivered order revenue of ₹18,97,452.05 and an AOV of ₹1,144.42.
- **City-wise Demand:** The top 10 cities contributed 87.35% of total order volume, with Delhi recording the highest number of orders.
- **Express Delivery:** Pune recorded the highest delayed Express delivery rate at 28.77%.
- **Seasonal Sales:** Fever & Cold sales increased by approximately 58.48% year-over-year during September–October 2026.
- **Diagnostic Services:** Fever Panel booking surges were identified in Delhi, Jaipur, and Lucknow.
- **Stock-out Analysis:** Three Fever & Cold products experienced stock-outs in both Delhi and Gurugram.
- **Phlebotomist Performance:** Gurpreet Yadav ranked first in Ahmedabad with 250 completed collections.
- **Generic Medicine Adoption:** 6,593 out of 63,863 fulfilled order items were switched to generic medicines, representing a 10.32% substitution rate.
- **Acquisition Channels:** Corporate recorded the highest AOV at ₹1,212.61.
- **Lab Collections:** Malaria Antigen recorded the highest missed or rescheduled collection share at 16.27%.
- **Customer Retention:** 503 repeat Diabetes medicine customers placed no order in October 2026.
- **Payment Analysis:** Wallet recorded the highest cancellation rate at 5.22%.

## SQL Concepts Applied

- SELECT, WHERE and ORDER BY
- GROUP BY and HAVING
- Aggregate functions
- INNER JOIN and multiple-table joins
- Common Table Expressions (CTEs)
- Subqueries
- CASE statements
- Date and time functions
- DENSE_RANK() and window functions
- Percentage calculations
- Self-joins
- Business metric calculations

## Repository Contents

| File | Description |
|---|---|
| `Tata1mg_Analysis.sql` | SQL queries developed to address all 13 business requirements. |
| `Tata1mg_Findings.docx` | Final findings report containing key observations, business implications and recommendations. |
| `README.md` | Project overview, tools, analysis scope and key findings. |

## Key Learnings

This project provided practical experience in translating business questions into SQL queries, working with relational databases, analysing operational and customer data, calculating business metrics, identifying trends, and communicating findings through structured reports.

It also helped me understand how SQL analysis can support business decisions across pharmacy operations, marketing, supply chain, and diagnostic services.

---

**Project Type:** SQL Data Analytics Project  
**Domain:** E-commerce | Pharmacy | Healthcare Operations  
**Database:** Microsoft SQL Server
