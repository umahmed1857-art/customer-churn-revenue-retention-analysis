# Customer Churn & Revenue Retention Analysis

An end-to-end data analysis project for a subscription software company: why customers churn, how much monthly revenue is lost, and which active customers are most at risk of leaving next.

**Tools:** Excel · SQL (SQLite) · Python (pandas, matplotlib, scikit-learn) · Power BI (DAX)

## 1. Project Overview

The business wanted answers to three questions:

1. How many customers are churning, and how much monthly recurring revenue (MRR) is being lost?
2. Which customer groups churn the most — by contract type, plan, acquisition channel, and segment?
3. Which active customers show the warning signs of churn, so the retention team can act before they leave?

## 2. Dataset Summary

Five linked tables covering 3,000 customers:

| Table | Rows | What it contains |
|---|---:|---|
| customers | 3,000 | Customer profile, segment, acquisition channel |
| subscriptions | 3,000 | Plan, contract type, monthly fee, status, churn reason |
| usage_monthly | 21,118 | Monthly logins, active days, features used, session length |
| payments | 20,717 | Payment status, late and failed payments |
| support_tickets | 4,484 | Support tickets, resolution time, satisfaction |

### Data cleaning (Excel)

- Filled 70 missing ages with the median age (39) and 55 missing acquisition channels with "Unknown".
- Standardized plan names to three values only: Basic, Standard, Premium. SQL validation caught 35 remaining lowercase plan names, corrected with an `UPDATE` so churn-by-plan returns exactly three rows.
- Removed 30 exact duplicate payment rows (20,747 → 20,717), verified by a SQL row-count check that also caught and removed 30 leftover blank-ID rows.
- Left 375 blank satisfaction scores blank rather than inventing ratings, and left end dates blank for active customers, where a blank is the correct value.
- Every cleaning decision was recorded in a data-quality log.

## 3. Key Results

| Metric | Result |
|---|---:|
| Total customers | 3,000 |
| Active customers | 2,126 |
| Churned customers | 874 |
| **Churn rate** | **29.13%** |
| Active MRR | $214,824.37 / month |
| Lost MRR | $66,067.04 / month (23.52% of total MRR) |
| High-risk active customers | 141 |
| Revenue at risk from high-risk customers | $6,924.77 / month |

## 4. SQL Analysis

Eleven SQL queries were written, covering overall KPIs, churn by contract type, plan, acquisition channel and segment, churn reasons, usage and payment behaviour (using CTEs and LEFT JOINs), cohort retention by signup month, and a 9-point risk score to flag high-risk active customers (using window functions).

Selected findings:

- **Contract type:** Month-to-Month customers churn at **39.23%**, versus 18.27% for One Year and 12.53% for Two Year contracts. Month-to-Month alone accounts for $45,904.75 of lost MRR per month.
- **Acquisition channel:** Paid Ads customers churn at **42.35%** — about 2.7× the Referral rate of **15.90%** — and account for $25,666.18 of lost MRR per month.
- **Plan:** Basic has the highest churn rate (**33.42%**), but Standard loses the most revenue (**$28,368.37/month**).
- **Segment:** Enterprise churns least (**12.30%**), versus 31.28% for Individual customers.
- **Top churn reasons:** Price (22.54% of churned customers), Low Usage (20.37%), and Poor Support (18.88%) together explain about 62% of all churn.
- **Early warning signs:** churned customers logged in less (7.92 vs 11.84 times a month), used fewer features (3.95 vs 5.48), and had roughly double the failed-payment rate (**18.26% vs 9.48%**).
- **High-risk list:** 141 active customers scored 6 or more on the 9-point risk score, representing **$6,924.77/month** of revenue at risk.

## 5. Python Analysis

A Python notebook (pandas, matplotlib, scikit-learn) reproduced the SQL results independently — the same 29.13% churn rate, the same contract and channel breakdowns, and the same usage and payment behaviour — then built a simple churn prediction model:

- **Model:** Logistic Regression
- **Accuracy:** 79.0%
- **Precision:** 72.48%
- **Recall:** 45.14%

The model is a starting point for flagging at-risk customers, not a final production system: recall of 45.14% means it catches just under half of the customers who actually churn, so it works best combined with the SQL risk score.

## 6. Power BI Dashboard

An executive dashboard in Power BI (dark navy theme, white KPI cards) showing total customers, churn rate, active and lost MRR, and revenue at risk, with churn by contract type and acquisition channel, top churn reasons, and dropdown slicers for plan, contract type, acquisition channel, and customer segment.

<img src="dashboard.png" alt="Customer Churn Dashboard" width="700">

## 7. Business Recommendations

1. **Move Month-to-Month customers to annual plans** with a discount or added features — this group churns at 39.23% and holds most of the lost revenue.
2. **Fix Paid Ads acquisition quality:** at 42.35% churn, these customers cost the most to acquire and leave the fastest; shift budget toward Referral and Organic Search, and set clearer expectations in ad copy.
3. **Act on the 141 high-risk customers now:** $6,924.77/month is at stake; a save offer or check-in call is far cheaper than replacing them.
4. **Watch failed payments as an early warning:** a failed payment roughly doubles churn risk, so retry logic and payment reminders should trigger a retention touch.
5. **Improve onboarding and feature adoption:** low usage is the second-biggest churn reason, so guided setup and usage nudges in the first months matter.
6. **Speed up support resolution:** churned customers waited longer for resolutions (14.15 vs 12.22 hours) and rated support lower.

## 8. Repository Files

- `README.md` — this file
- `dashboard.png` — Power BI dashboard image shown above
- `customer_churn_queries.sql` — the 11 SQL queries
- `customer_churn_analysis.ipynb` — Python notebook (EDA + churn model)
- `customer_churn_dashboard.pbix` — Power BI dashboard file
- Cleaned CSV files for the five tables
- Executive summary document

## 9. Limitations

- This is practice data prepared for portfolio purposes, modelled on a subscription software business.
- Cohort retention for recent signup months looks stronger partly because those customers have had less time to churn.
- The prediction model is a simple baseline; it has not been tuned or validated for production use.

---

*Built by Nada Abdul Qader, Junior Data Analyst — Edmonton, AB.*
