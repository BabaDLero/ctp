-- CTP 4 - Exercise 2 STARTER (run as shopfast_admin after 00_setup_analytics.sql)
-- Goal: each job sees only what it needs. Check with:  python test_access.py

-- 1. Group roles = jobs, not people (done for you)
DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'analyst')      THEN CREATE ROLE analyst NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'marketing')    THEN CREATE ROLE marketing NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'data_science') THEN CREATE ROLE data_science NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'support_fr')   THEN CREATE ROLE support_fr NOLOGIN; END IF;
END $$;
GRANT analyst TO ana; GRANT marketing TO mkt; GRANT data_science TO ds; GRANT support_fr TO sup_fr;

-- Raw data is available only to its owner/admin. Give jobs access to the
-- curated analytics schema, then grant only the views/tables they require.
REVOKE ALL ON SCHEMA raw FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA raw FROM PUBLIC;
REVOKE ALL ON SCHEMA analytics FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA analytics FROM PUBLIC;
GRANT USAGE ON SCHEMA analytics TO analyst, marketing, data_science, support_fr;

-- Analysts receive masked customer attributes and the curated order facts.
CREATE OR REPLACE VIEW analytics.v_customers_masked AS
SELECT customer_id,
       left(first_name, 1) AS first_initial,
       CASE WHEN email ~ '^[^@]+@[^@]+$'
            THEN regexp_replace(email, '^([^@])[^@]*(@.*)$', '\1***\2')
            ELSE NULL
       END AS email_masked,
       country_code,
       loyalty_tier,
       (birth_year / 10) * 10 AS birth_decade
FROM analytics.customers;
GRANT SELECT ON analytics.v_customers_masked, analytics.orders TO analyst;

-- No order history or non-consenting customers are exposed to marketing.
CREATE OR REPLACE VIEW analytics.v_marketing_audience AS
SELECT customer_id, first_name, email, loyalty_tier
FROM analytics.customers
WHERE has_marketing_consent IS TRUE;
GRANT SELECT ON analytics.v_marketing_audience TO marketing;

-- Training-only salt from the exercise. Production keys must be managed outside SQL/source control.
CREATE OR REPLACE VIEW analytics.v_ds_churn_features AS
WITH order_features AS (
    SELECT customer_id,
           count(*) AS order_count,
           coalesce(sum(total_amount_eur), 0)::numeric(12,2) AS lifetime_order_value_eur,
           max(order_date) AS last_order_date
    FROM analytics.orders
    GROUP BY customer_id
)
SELECT encode(sha256(convert_to(c.customer_id::text || ':your-salt', 'UTF8')), 'hex') AS customer_pseudo_id,
       coalesce(o.order_count, 0) AS order_count,
       coalesce(o.lifetime_order_value_eur, 0)::numeric(12,2) AS lifetime_order_value_eur,
       o.last_order_date
FROM analytics.customers AS c
LEFT JOIN order_features AS o USING (customer_id);
GRANT SELECT ON analytics.v_ds_churn_features TO data_science;

-- Support can read only the fields needed to resolve French customer cases.
GRANT SELECT (customer_id, first_name, last_name, phone, country_code)
    ON analytics.customers TO support_fr;
ALTER TABLE analytics.customers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS support_fr_french_customers ON analytics.customers;
CREATE POLICY support_fr_french_customers
    ON analytics.customers
    FOR SELECT TO support_fr
    USING (country_code = 'FR');
