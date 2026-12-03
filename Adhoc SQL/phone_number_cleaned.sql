-- ============================================================
-- phone_number_cleaned — Daily rebuild (ODPS SQL / MaxCompute)
-- ------------------------------------------------------------
-- Purpose: normalise phone numbers from dwd_ph_fenqi into one
-- lookup table (customer / agent / dealer / contact person).
--
-- This is the UPSTREAM node of duplicate_phone_report.sql.
-- The report reads this table, so this node must run FIRST.
--
-- DataWorks scheduling (set on the ODPS SQL node):
--   Node type : ODPS SQL
--   Cycle     : Day (daily)
--   Cron      : 00 00 02 * * ?     (02:00 AM daily)
--
-- This table is a NON-partitioned "latest snapshot": every run
-- replaces the whole table with the current day's data. If you
-- later want history, switch to PARTITION (dt = '${bizdate}').
-- ============================================================

CREATE TABLE IF NOT EXISTS pb_biz_bi.phone_number_cleaned (
    record_id      STRING,
    source_column  STRING,
    raw_number     STRING,
    cleaned_number STRING,
    role           STRING,     -- Customer / Agent / Dealer / ContactPerson
    entity_name    STRING,     -- name of the person/shop
    city_name      STRING,
    state_name     STRING,
    created_at     DATETIME                                                                                                                                                  
);

INSERT OVERWRITE TABLE pb_biz_bi.phone_number_cleaned
SELECT order_no,
       'mobile_no',
       mobile_no,
       REGEXP_REPLACE(REGEXP_REPLACE(REGEXP_REPLACE(TRIM(mobile_no), '[^0-9+]', ''), '^00', '+'), '^\\+63', '63'),
       'Customer',
       customer_name,
       city_name,
       dealer_state_name,
       GETDATE()
FROM tb_bidata.dwd_ph_fenqi
WHERE mobile_no IS NOT NULL AND is_test_order = 0 AND country_code = 'PH'

UNION ALL

SELECT order_no,
       'agent_phone',
       agent_phone,
       REGEXP_REPLACE(REGEXP_REPLACE(REGEXP_REPLACE(TRIM(agent_phone), '[^0-9+]', ''), '^00', '+'), '^\\+63', '63'),
       'Agent',
       agent_name,
       city_name,
       dealer_state_name,
       GETDATE()
FROM tb_bidata.dwd_ph_fenqi
WHERE agent_phone IS NOT NULL AND is_test_order = 0 AND country_code = 'PH'

UNION ALL

SELECT order_no,
       'dealer_phone',
       dealer_phone,
       REGEXP_REPLACE(REGEXP_REPLACE(REGEXP_REPLACE(TRIM(dealer_phone), '[^0-9+]', ''), '^00', '+'), '^\\+63', '63'),
       'Dealer',
       shop_name,
       city_name,
       dealer_state_name,
       GETDATE()
FROM tb_bidata.dwd_ph_fenqi
WHERE dealer_phone IS NOT NULL AND is_test_order = 0 AND country_code = 'PH'

UNION ALL

SELECT order_no,
       'contact_person',
       GET_JSON_OBJECT(contact_infos, '$[0].mobileNo'),
       REGEXP_REPLACE(REGEXP_REPLACE(REGEXP_REPLACE(TRIM(GET_JSON_OBJECT(contact_infos, '$[0].mobileNo')), '[^0-9+]', ''), '^00', '+'), '^\\+63', '63'),
       'ContactPerson',
       GET_JSON_OBJECT(contact_infos, '$[0].fullName'),
       city_name,
       dealer_state_name,
       GETDATE()
FROM tb_bidata.dwd_ph_fenqi
WHERE contact_infos IS NOT NULL
  AND GET_JSON_OBJECT(contact_infos, '$[0].mobileNo') IS NOT NULL
  AND is_test_order = 0
  AND country_code = 'PH';
