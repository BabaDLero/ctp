-- Public-safe template. Supply identifiers only in the restricted execution
-- environment: psql -v target_customer_ids='id1,id2' -f erase_customer.sql
-- Run as the database admin after the analytics setup and RBAC scripts.
BEGIN;

CREATE SCHEMA IF NOT EXISTS governance;
REVOKE ALL ON SCHEMA governance FROM PUBLIC;
CREATE TABLE IF NOT EXISTS governance.erasure_log (
    event_id BIGSERIAL PRIMARY KEY,
    request_ref TEXT NOT NULL,
    object_name TEXT NOT NULL,
    action TEXT NOT NULL,
    rows_affected BIGINT NOT NULL,
    executed_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    executed_by TEXT NOT NULL DEFAULT current_user
);
REVOKE ALL ON ALL TABLES IN SCHEMA governance FROM PUBLIC;

CREATE TEMP TABLE erasure_targets AS
SELECT customer_id
FROM raw.customers
WHERE customer_id = ANY (string_to_array(:'target_customer_ids', ','));

CREATE TEMP TABLE erasure_order_ids AS
SELECT order_id
FROM raw.orders
WHERE customer_id IN (SELECT customer_id FROM erasure_targets);

DO $$
DECLARE
    affected BIGINT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM erasure_targets) THEN
        RAISE EXCEPTION 'No target accounts matched; refusing erasure';
    END IF;

    UPDATE analytics.orders
       SET customer_id = NULL
     WHERE order_id IN (SELECT order_id::INTEGER FROM erasure_order_ids);
    GET DIAGNOSTICS affected = ROW_COUNT;
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'analytics.orders', 'ANONYMISE customer link', affected);

    DELETE FROM analytics.customers
     WHERE customer_id IN (SELECT customer_id::INTEGER FROM erasure_targets);
    GET DIAGNOSTICS affected = ROW_COUNT;
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'analytics.customers', 'DELETE customer rows', affected);

    UPDATE raw.orders
       SET customer_id = NULL
     WHERE order_id IN (SELECT order_id FROM erasure_order_ids);
    GET DIAGNOSTICS affected = ROW_COUNT;
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'raw.orders', 'ANONYMISE customer link; retain accounting record', affected);

    SELECT count(*) INTO affected
      FROM raw.order_items
     WHERE order_id IN (SELECT order_id FROM erasure_order_ids);
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'raw.order_items', 'KEEP minimum invoice lines until retention expires', affected);

    UPDATE raw.payments
       SET card_last4 = NULL
     WHERE order_id IN (SELECT order_id FROM erasure_order_ids);
    GET DIAGNOSTICS affected = ROW_COUNT;
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'raw.payments', 'ANONYMISE card fragment; retain accounting record', affected);

    DELETE FROM raw.support_tickets
     WHERE customer_id IN (SELECT customer_id FROM erasure_targets);
    GET DIAGNOSTICS affected = ROW_COUNT;
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'raw.support_tickets', 'DELETE ticket text and notes', affected);

    DELETE FROM raw.marketing_campaign_export
     WHERE customer_id IN (SELECT customer_id FROM erasure_targets);
    GET DIAGNOSTICS affected = ROW_COUNT;
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'raw.marketing_campaign_export', 'DELETE campaign recipient rows', affected);

    DELETE FROM raw.customers
     WHERE customer_id IN (SELECT customer_id FROM erasure_targets);
    GET DIAGNOSTICS affected = ROW_COUNT;
    INSERT INTO governance.erasure_log (request_ref, object_name, action, rows_affected)
    VALUES ('DSAR-CASE-REDACTED', 'raw.customers', 'DELETE customer account rows', affected);
END $$;

COMMIT;

-- Verification (run in the same psql session; no identifiers are printed):
SELECT 'raw.customers' AS object, count(*) AS remaining
FROM raw.customers WHERE customer_id IN (SELECT customer_id FROM erasure_targets)
UNION ALL
SELECT 'raw.support_tickets', count(*)
FROM raw.support_tickets WHERE customer_id IN (SELECT customer_id FROM erasure_targets)
UNION ALL
SELECT 'raw.marketing_campaign_export', count(*)
FROM raw.marketing_campaign_export WHERE customer_id IN (SELECT customer_id FROM erasure_targets)
UNION ALL
SELECT 'analytics.customers', count(*)
FROM analytics.customers
WHERE customer_id IN (SELECT customer_id::INTEGER FROM erasure_targets)
UNION ALL
SELECT 'analytics.orders customer links', count(*)
FROM analytics.orders
WHERE order_id IN (SELECT order_id::INTEGER FROM erasure_order_ids)
  AND customer_id IS NOT NULL
UNION ALL
SELECT 'raw.orders customer links', count(*)
FROM raw.orders
WHERE order_id IN (SELECT order_id FROM erasure_order_ids)
  AND customer_id IS NOT NULL
UNION ALL
SELECT 'raw.payments card fragments', count(*)
FROM raw.payments
WHERE order_id IN (SELECT order_id FROM erasure_order_ids)
  AND card_last4 IS NOT NULL;
