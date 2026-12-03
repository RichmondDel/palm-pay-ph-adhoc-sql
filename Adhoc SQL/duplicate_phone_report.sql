-- Duplicate phone number / cross-entity linkage report
-- Flags phone numbers shared across DIFFERENT roles and DIFFERENT entities
-- (e.g., a customer's number that also appears on an agent/dealer record).
-- Pure transaction repetition (same entity + same role) is excluded via HAVING.

CREATE TABLE IF NOT EXISTS pb_biz_bi.duplicate_phone_report_test (
    cleaned_number STRING,
    occurrences BIGINT,        -- distinct entities sharing the number
    linked_pairs BIGINT,       -- distinct entity + role links
    record_count BIGINT,       -- distinct records/transactions tied to the number
    entities STRING,
    roles STRING,
    cities STRING,
    states STRING,
    agents STRING,
    dealers STRING,
    contact_persons STRING,
    order_ids STRING,
    agent_orders STRING,
    overlap_type STRING,
    last_updated TIMESTAMP
);
--PARTITIONED BY (dt STRING);

INSERT OVERWRITE TABLE pb_biz_bi.duplicate_phone_report_test
SELECT
    cleaned_number,
    COUNT(DISTINCT entity_name)                         AS occurrences,
    COUNT(DISTINCT CONCAT(entity_name, ':', role))      AS linked_pairs,
    COUNT(DISTINCT record_id)                           AS record_count,
    CONCAT_WS(',', COLLECT_SET(entity_name))            AS entities,
    CONCAT_WS(',', COLLECT_SET(role))                   AS roles,
    CONCAT_WS(',', COLLECT_SET(city_name))              AS cities,
    CONCAT_WS(',', COLLECT_SET(state_name))             AS states,
    CONCAT_WS(',', COLLECT_SET(CASE WHEN role = 'Agent' THEN entity_name END)) AS agents,   -- list of agents
    CONCAT_WS(',', COLLECT_SET(CASE WHEN role = 'Dealer' THEN entity_name END)) AS dealers, -- list of dealers
    CONCAT_WS(',', COLLECT_SET(CASE WHEN role = 'ContactPerson' THEN entity_name END)) AS contact_persons, -- list of contact persons
    CONCAT_WS(',', COLLECT_SET(record_id)) AS order_ids, -- NEW: all order IDs tied to the number
    CONCAT_WS(',', COLLECT_SET(CASE WHEN role = 'Agent' THEN CONCAT(entity_name, ':', record_id) END)) AS agent_orders, -- NEW: agent + order linkage
    CASE
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Customer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Agent') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Dealer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'ContactPerson')
        THEN 'Customer+Agent+Dealer+ContactPerson'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Customer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Agent') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Dealer')
        THEN 'Customer+Agent+Dealer'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Customer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Agent') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'ContactPerson')
        THEN 'Customer+Agent+ContactPerson'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Customer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Dealer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'ContactPerson')
        THEN 'Customer+Dealer+ContactPerson'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Agent') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Dealer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'ContactPerson')
        THEN 'Agent+Dealer+ContactPerson'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Customer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Agent')
        THEN 'Customer+Agent'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Customer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Dealer')
        THEN 'Customer+Dealer'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Customer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'ContactPerson')
        THEN 'Customer+ContactPerson'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Agent') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'Dealer')
        THEN 'Agent+Dealer'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Agent') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'ContactPerson')
        THEN 'Agent+ContactPerson'
        WHEN ARRAY_CONTAINS(COLLECT_SET(role), 'Dealer') 
         AND ARRAY_CONTAINS(COLLECT_SET(role), 'ContactPerson')
        THEN 'Dealer+ContactPerson'
        ELSE 'Single Role'
    END AS overlap_type,
    CURRENT_TIMESTAMP()         AS last_updated
FROM phone_number_cleaned
GROUP BY cleaned_number
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;
