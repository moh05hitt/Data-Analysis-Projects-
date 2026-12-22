-- ============================================================================
-- PROJECT: SaaS Customer Churn & Revenue Risk Analysis
-- SKILLS: Relational Schema Design, JOINs, CASE Segmentation, CTEs, Window Functions
-- ============================================================================

-- 1. SCHEMA SETUP: Customers & Monthly Usage/Billing Logs
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(50),
    plan_type VARCHAR(20),      
    monthly_fee DECIMAL(10, 2),
    signup_date DATE,
    status VARCHAR(15)        
);

CREATE TABLE usage_logs (
    log_id INT PRIMARY KEY,
    customer_id INT,
    logins_last_30_days INT,
    support_tickets INT,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- 2. SAMPLE DATA INSERTION
INSERT INTO customers VALUES
(101, 'Aarav Tech', 'Enterprise', 500.00, '2025-01-15', 'Active'),
(102, 'Meera Retail', 'Pro', 150.00, '2025-03-10', 'Churned'),
(103, 'Kiran Logistics', 'Basic', 50.00, '2025-06-01', 'Active'),
(104, 'Nova Solutions', 'Enterprise', 500.00, '2025-02-20', 'Churned'),
(105, 'Zenith Media', 'Pro', 150.00, '2025-04-12', 'Active'),
(106, 'Pulse Health', 'Basic', 50.00, '2025-07-19', 'Churned'),
(107, 'Orbit Systems', 'Enterprise', 500.00, '2025-05-05', 'Active'),
(108, 'Apex Traders', 'Pro', 150.00, '2025-08-22', 'Active');

INSERT INTO usage_logs VALUES
(1, 101, 28, 0),
(2, 102, 2, 5),
(3, 103, 15, 1),
(4, 104, 1, 6),
(5, 105, 22, 1),
(6, 106, 3, 4),
(7, 107, 4, 3),
(8, 108, 19, 0);

-- ============================================================================
-- BUSINESS ANALYSIS QUERIES
-- ============================================================================

-- Q1: Calculate Churn Rate & Total Monthly Revenue Lost per Subscription Plan
SELECT 
    plan_type,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(100.0 * SUM(CASE WHEN status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*), 2) AS churn_rate_pct,
    SUM(CASE WHEN status = 'Churned' THEN monthly_fee ELSE 0 END) AS monthly_revenue_lost
FROM customers
GROUP BY plan_type
ORDER BY monthly_revenue_lost DESC;

-- Q2: Early Warning System - Flag Active Customers at High Risk of Churning
-- Logic: Active users with low logins (< 5) AND multiple support tickets (>= 3)
SELECT 
    c.customer_id,
    c.customer_name,
    c.plan_type,
    c.monthly_fee,
    u.logins_last_30_days,
    u.support_tickets,
    CASE 
        WHEN u.logins_last_30_days < 5 AND u.support_tickets >= 3 THEN 'High Churn Risk'
        WHEN u.logins_last_30_days < 10 THEN 'Medium Risk'
        ELSE 'Healthy'
    END AS account_health
FROM customers c
JOIN usage_logs u ON c.customer_id = u.customer_id
WHERE c.status = 'Active'
ORDER BY c.monthly_fee DESC;

-- Q3: Compare Average Support Tickets Between Churned vs. Active Customers
SELECT 
    c.status,
    ROUND(AVG(u.logins_last_30_days), 1) AS avg_monthly_logins,
    ROUND(AVG(u.support_tickets), 1) AS avg_support_tickets
FROM customers c
JOIN usage_logs u ON c.customer_id = u.customer_id
GROUP BY c.status;

-- Q4: Rank Active Customers by Revenue Contribution Within Each Plan (Window Function)
SELECT 
    plan_type,
    customer_name,
    monthly_fee,
    RANK() OVER (PARTITION BY plan_type ORDER BY monthly_fee DESC, customer_id ASC) AS plan_rank
FROM customers
WHERE status = 'Active';

-- Q5: Identify Customers Generating Above-Average Monthly Revenue Using a CTE
WITH avg_revenue AS (
    SELECT AVG(monthly_fee) AS overall_avg FROM customers
)
SELECT 
    c.customer_name,
    c.plan_type,
    c.monthly_fee,
    c.status
FROM customers c
CROSS JOIN avg_revenue a
WHERE c.monthly_fee > a.overall_avg;
