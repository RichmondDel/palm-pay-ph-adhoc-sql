-- ============================================================
-- Lookup Script (single search value, multiple lookup modes)
-- Returns every order where the search value matches one of:
--   phone, order number, agent name, dealer name, or customer name.
--
-- HOW TO USE:
--   Option A (manual): replace ${lookup_type} and ${search_value}
--       below, e.g. lookup_type = 'phone' and
--       search_value = '006309564014066' (keep the single quotes).
--   Option B (DataWorks SQL node): leave ${lookup_type} and
--       ${search_value} as-is and define scheduling parameters
--       named "lookup_type" and "search_value".
--
-- lookup_type options:
--   'phone'         -> customer mobile / contact mobile / agent phone / dealer phone
--   'order_no'      -> order_no
--   'agent_name'    -> agent_name
--   'dealer_name'   -> dealer_name
--   'customer_name' -> customer_name
-- ============================================================

WITH checks AS (
    SELECT
        order_no,
        loan_date,
        loan_status,
        mobile_no   AS CusMob,
        customer_name,
        city_name,
        state_name,
        agent_name,
        agent_phone AS AgentMob,
        agent_state_name,
        agent_area_name,
        shop_name,
        dealer_name,
        dealer_phone AS DealerMob,
        dealer_state_name,
        dealer_area_name,
        GET_JSON_OBJECT(contact_infos, '$[0].relationsShip') AS contact_relationsShip,
        GET_JSON_OBJECT(contact_infos, '$[0].fullName')      AS contact_fullName,
        GET_JSON_OBJECT(contact_infos, '$[0].mobileNo')      AS contact_mobNo,
        audit_time
    FROM tb_bidata.dwd_ph_fenqi
    WHERE
        (
              ('${lookup_type}' = 'phone' AND (
                     GET_JSON_OBJECT(contact_infos, '$[0].mobileNo') = '${search_value}'
                  OR mobile_no   = '${search_value}'
                  OR agent_phone = '${search_value}'
                  OR dealer_phone= '${search_value}'
              ))
           OR ('${lookup_type}' = 'order_no'      AND order_no      = '${search_value}')
           OR ('${lookup_type}' = 'agent_name'    AND agent_name    = '${search_value}')
           OR ('${lookup_type}' = 'dealer_name'   AND dealer_name   = '${search_value}')
           OR ('${lookup_type}' = 'customer_name' AND customer_name = '${search_value}')
        )
        AND is_test_order = 0
        AND country_code = 'PH'
)
SELECT
    order_no,
    loan_date,
    loan_status,
    CusMob,
    customer_name,
    city_name,
    state_name,
    agent_name,
    AgentMob,
    agent_state_name,
    agent_area_name,
    shop_name,
    dealer_name,
    DealerMob,
    dealer_state_name,
    dealer_area_name,
    contact_relationsShip,
    contact_fullName,
    contact_mobNo,
    audit_time
FROM checks
ORDER BY loan_date DESC;

-- ============================================================
-- EXAMPLES
--   Phone:     ${lookup_type} = 'phone'         , ${search_value} = '006309564014066'
--   Order:     ${lookup_type} = 'order_no'      , ${search_value} = '26071637o20b4900'
--   Agent:     ${lookup_type} = 'agent_name'    , ${search_value} = 'John Michael Fesarillo'
--   Dealer:    ${lookup_type} = 'dealer_name'   , ${search_value} = 'Some Dealer'
--   Customer:  ${lookup_type} = 'customer_name' , ${search_value} = 'Juan Dela Cruz'
-- ============================================================
