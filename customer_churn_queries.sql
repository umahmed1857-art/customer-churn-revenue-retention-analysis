-- Query 1: Churn overview
SELECT
    count(*) AS total_customers,
	SUM(CASE WHEN status = 'Active' THEN 1 ELSE 0 END) AS active_customers,
	SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
	ROUND(
	    100.0 * SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) / count(*),
		2
	) AS churn_rate_percent
FROM subscriptions;

-- Query 2: Monthly revenue kept and lost
SELECT
    ROUND(SUM(CASE WHEN status = 'Active' THEN monthly_fee ELSE 0 END), 2) AS active_mrr,	
	ROUND(SUM(CASE WHEN status = 'Churned' THEN monthly_fee ELSE 0 END), 2) AS lost_mrr,	
	ROUND(
        100.0 * SUM(CASE WHEN status = 'Churned' THEN monthly_fee ELSE 0 END) / SUM(monthly_fee),
	    2
	) AS lost_mrr_percent
FROM subscriptions;

-- Query 3: Churn by contract type
SELECT
    contract_type,
	COUNT(*) AS total_customers,
	SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
	ROUND(
	    100.0 * SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*),
		2
	) AS churn_rate_percent,
	ROUND(SUM(CASE WHEN status = 'Churned' THEN monthly_fee ELSE 0 END), 2) AS lost_mrr
FROM subscriptions
GROUP BY contract_type
ORDER BY churn_rate_percent DESC;

-- Query 4: Churn by plan
SELECT
    plan,
	COUNT(*) AS total_customers,
	SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
	ROUND(
	    100.0 * SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*),
		2
	) AS churn_rate_percent,
	ROUND(SUM(CASE WHEN status = 'Churned' THEN monthly_fee ELSE 0 END), 2) AS lost_mrr
FROM subscriptions
GROUP BY plan
ORDER BY churn_rate_percent DESC;	

-- Fix plan capitalization
UPDATE subscriptions 
SET plan = CASE LOWER(plan)
    WHEN 'basic' THEN 'Basic'
    WHEN 'standard' THEN 'Standard'
 	WHEN 'premium' THEN 'Premium'
	ELSE plan
END;	

-- Query 5: Churn by acquisition channel
SELECT
    c.acquisition_channel,
	COUNT(*) AS total_customers,
	SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
	ROUND(
	    100.0 * SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*),
		2
	) AS churn_rate_percent,
	ROUND(SUM(CASE WHEN s.status = 'Churned' THEN s.monthly_fee ELSE 0 END), 2) AS lost_mrr
FROM customers c
JOIN subscriptions s
    ON c.customer_id = s.customer_id
GROUP BY c.acquisition_channel
ORDER BY churn_rate_percent DESC;	

-- Query 6: Churn by customer segment
SELECT
    c.customer_segment,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        100.0 * SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS churn_rate_percent,
    ROUND(SUM(CASE WHEN s.status = 'Churned' THEN s.monthly_fee ELSE 0 END), 2) AS lost_mrr
FROM customers c
JOIN subscriptions s
    ON c.customer_id = s.customer_id
GROUP BY c.customer_segment
ORDER BY churn_rate_percent DESC;

-- Query 7: Churn reasons
SELECT
    churn_reason,
    COUNT(*) AS churned_customers,
    ROUND(
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM subscriptions WHERE status = 'Churned'),
        2
    ) AS percent_of_churned,
    ROUND(SUM(monthly_fee), 2) AS lost_mrr
FROM subscriptions
WHERE status = 'Churned'
GROUP BY churn_reason
ORDER BY churned_customers DESC;

-- Query 8: Usage behaviour by status
WITH usage_per_customer AS (
    SELECT
        customer_id,
        AVG(logins) AS avg_logins,
        AVG(active_days) AS avg_active_days,
        AVG(features_used) AS avg_features_used,
        AVG(avg_session_minutes) AS avg_session_minutes
    FROM usage_monthly
    GROUP BY customer_id
)
SELECT
    s.status,
    COUNT(*) AS customers,
    ROUND(AVG(u.avg_logins), 2) AS avg_monthly_logins,
    ROUND(AVG(u.avg_active_days), 2) AS avg_active_days,
    ROUND(AVG(u.avg_features_used), 2) AS avg_features_used,
    ROUND(AVG(u.avg_session_minutes), 2) AS avg_session_minutes
FROM subscriptions s
JOIN usage_per_customer u
    ON s.customer_id = u.customer_id
GROUP BY s.status
ORDER BY s.status;

-- Query 9: Support and payment behaviour by status
WITH support_per_customer AS (
    SELECT
        customer_id,
        COUNT(*) AS tickets,
        AVG(resolution_hours) AS avg_resolution_hours,
        AVG(satisfaction_score) AS avg_satisfaction
    FROM support_tickets
    GROUP BY customer_id
),
payment_per_customer AS (
    SELECT
        customer_id,
        100.0 * SUM(CASE WHEN payment_status = 'Late' THEN 1 ELSE 0 END) / COUNT(*) AS late_payment_rate,
        100.0 * SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) / COUNT(*) AS failed_payment_rate,
        AVG(late_days) AS avg_late_days
    FROM payments
    GROUP BY customer_id
)
SELECT
    s.status,
    COUNT(*) AS customers,
    ROUND(AVG(COALESCE(t.tickets, 0)), 2) AS avg_support_tickets,
    ROUND(AVG(t.avg_resolution_hours), 2) AS avg_resolution_hours,
    ROUND(AVG(t.avg_satisfaction), 2) AS avg_satisfaction,
    ROUND(AVG(p.late_payment_rate), 2) AS late_payment_rate_percent,
    ROUND(AVG(p.failed_payment_rate), 2) AS failed_payment_rate_percent,
    ROUND(AVG(p.avg_late_days), 2) AS avg_late_days
FROM subscriptions s
LEFT JOIN support_per_customer t
    ON s.customer_id = t.customer_id
LEFT JOIN payment_per_customer p
    ON s.customer_id = p.customer_id
GROUP BY s.status
ORDER BY s.status;

-- Query 10: Cohort retention by signup month
SELECT
    SUBSTR(c.signup_date, -4) || '-' || PRINTF('%02d', CAST(SUBSTR(c.signup_date, 1, INSTR(c.signup_date, '/') - 1) AS INTEGER)) AS cohort_month,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN s.status = 'Active' THEN 1 ELSE 0 END) AS active_customers,
    SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        100.0 * SUM(CASE WHEN s.status = 'Active' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS retention_rate_percent,
    ROUND(
        100.0 * SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS churn_rate_percent
FROM customers c
JOIN subscriptions s
    ON c.customer_id = s.customer_id
GROUP BY cohort_month
ORDER BY cohort_month;

-- Query 11: High-risk active customers and revenue at risk
WITH usage_per_customer AS (
    SELECT customer_id, AVG(logins) AS avg_logins
    FROM usage_monthly
    GROUP BY customer_id
),
payment_per_customer AS (
    SELECT
        customer_id,
        100.0 * SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) / COUNT(*) AS failed_payment_rate
    FROM payments
    GROUP BY customer_id
),
support_per_customer AS (
    SELECT customer_id, AVG(satisfaction_score) AS avg_satisfaction
    FROM support_tickets
    GROUP BY customer_id
),
scored_customers AS (
    SELECT
        c.customer_id,
        c.acquisition_channel,
        s.plan,
        s.contract_type,
        s.monthly_fee,
        u.avg_logins,
        p.failed_payment_rate,
        t.avg_satisfaction,
        (CASE WHEN s.contract_type = 'Month-to-Month' THEN 2 ELSE 0 END) +
        (CASE WHEN s.plan = 'Basic' THEN 1 ELSE 0 END) +
        (CASE WHEN c.acquisition_channel IN ('Paid Ads', 'Social Media') THEN 1 ELSE 0 END) +
        (CASE WHEN u.avg_logins < 8 THEN 2 ELSE 0 END) +
        (CASE WHEN p.failed_payment_rate >= 15 THEN 2 ELSE 0 END) +
        (CASE WHEN t.avg_satisfaction < 3.5 THEN 1 ELSE 0 END) AS risk_score
    FROM customers c
    JOIN subscriptions s
        ON c.customer_id = s.customer_id
    LEFT JOIN usage_per_customer u
        ON c.customer_id = u.customer_id
    LEFT JOIN payment_per_customer p
        ON c.customer_id = p.customer_id
    LEFT JOIN support_per_customer t
        ON c.customer_id = t.customer_id
    WHERE s.status = 'Active'
)
SELECT
    customer_id,
    plan,
    contract_type,
    acquisition_channel,
    monthly_fee,
    ROUND(avg_logins, 2) AS avg_logins,
    ROUND(failed_payment_rate, 2) AS failed_payment_rate_percent,
    ROUND(avg_satisfaction, 2) AS avg_satisfaction,
    risk_score,
    COUNT(*) OVER () AS high_risk_customers,
    ROUND(SUM(monthly_fee) OVER (), 2) AS revenue_at_risk
FROM scored_customers
WHERE risk_score >= 6
ORDER BY risk_score DESC, monthly_fee DESC
LIMIT 20;

