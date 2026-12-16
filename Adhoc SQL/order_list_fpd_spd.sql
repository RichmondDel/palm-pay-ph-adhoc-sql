--odps sql 
--********************************************************************--
--author:richmond
--create time:2026-11-10 09:24:21
--********************************************************************--
WITH ranked_bills AS (
    SELECT 
        a.order_no,
        a.loan_no,
        a.loan_time,
        a.loan_status,
        a.full_name AS customer_name,
        a.customer_type,
        a.mobile_no,
        a.email,
        a.occupation,
        a.address,
        a.area_name,
        a.city_name,
        a.state_name,
        da.user_id AS agent_id,
        CASE da.identity_type
            WHEN 1 THEN 'ALDI (Dealer Agent)'
            WHEN 2 THEN 'Brand Agent'
            WHEN 3 THEN 'PalmPay Agent'
            ELSE 'unknown' END  AS agent_Identity,
        da.full_name AS agent_name,
        da.phone_number AS agent_phone,
        da.email AS agent_email,
        da.street_address_no AS agent_street_address,
        da.state_name AS agent_state_name,
        da.area_name AS agent_area_name,
        a.owner_id AS dealer_id,
        dd.full_name AS dealer_name,
        dd.phone_number AS dealer_phone,
        dd.email AS dealer_email,
        dd.street_address_no AS dealer_street_address,
        dd.area_name AS dealer_area_name,
        dd.state_name AS dealer_state_name,
        f.shop_id,
        f.shop_name,
        f.state_name AS Shop_State,
        f.area_name  AS Shop_Area,
        f.lga_name  AS Shop_City,
        f.street_address_no AS Shop_Street,
        GET_JSON_OBJECT(a.contact_infos, '$[0].relationsShip') AS contact_relationsShip,
        GET_JSON_OBJECT(a.contact_infos, '$[0].fullName')      AS contact_fullName,
        GET_JSON_OBJECT(a.contact_infos, '$[0].mobileNo')      AS contact_mobileNo,
        GET_JSON_OBJECT(a.work_info, '$.workContact')          AS Work_Contact,
        GET_JSON_OBJECT(a.work_info, '$.workContactMobileNo')  AS WorkContactMobileNo,
        -- Has any installment currently in ACTIVE overdue (status 2)?
        MAX(CASE WHEN b.repayment_status_dw = 2 THEN 1 ELSE 0 END) OVER (PARTITION BY a.loan_no) AS has_active_overdue,
        -- Earliest installment that is STILL overdue: the customer's first missed
        -- payment that has not been settled. A non-payer's first overdue term is 1
        -- (FPD); someone who paid FPD late but missed SPD shows term 2 (SPD).
        FIRST_VALUE(b.current_term) OVER (
            PARTITION BY a.loan_no
            ORDER BY
                CASE WHEN b.repayment_status_dw = 2 THEN 0 ELSE 1 END,
                b.current_term ASC,
                b.repayment_date ASC
        ) AS earliest_overdue_term,
        FIRST_VALUE(b.repayment_date) OVER (
            PARTITION BY a.loan_no
            ORDER BY
                CASE WHEN b.repayment_status_dw = 2 THEN 0 ELSE 1 END,
                b.current_term ASC,
                b.repayment_date ASC
        ) AS earliest_overdue_date,
        ROW_NUMBER() OVER (
            PARTITION BY a.loan_no 
            ORDER BY DATEDIFF(CURRENT_DATE(), b.repayment_date, 'dd') DESC
        ) AS rn,
        a.brand,
        GET_JSON_OBJECT(a.transsnet_phone_model, '$.modelMarketName')  AS Phone_Model,
        g.sku_model,
        a.mobile_price - nvl(cast((GET_JSON_OBJECT(GET_JSON_OBJECT(a.markup_infos, '$[0].markUpAmount'),'$.$numberLong')) as bigint),0) as mobile_price,
        a.bd_phone_lock_trigger_no,
        g.device_locked,
        a.gmt_created AS Application_time,
        a.gmt_modified,
        b.gmt_created AS gmt_created1,
        b.gmt_modified AS gmt_modified1,
        b.start_date
    FROM Customer_Data a -- customer info
    LEFT JOIN Loan_Data b  --loan info
        ON a.loan_no = b.loan_no
        AND b.pt = TO_CHAR(CURRENT_DATE() - 1, 'yyyymmdd')
        AND b.country_code = 'PH'
        AND b.is_deleted = 0
    LEFT JOIN Agent_Data da -- agent info
        ON da.user_id = a.bp_id
        AND da.pt = TO_CHAR(CURRENT_DATE() - 1, 'yyyymmdd')
        AND da.user_type = 3
        AND da.is_deleted = 0
    LEFT JOIN Dealer_Data dd --dealer info
        ON dd.user_id = a.owner_id
        AND dd.pt = TO_CHAR(CURRENT_DATE() - 1, 'yyyymmdd')
        AND dd.user_type = 2
        AND dd.is_deleted = 0
    LEFT JOIN Shop_Data f
        ON a.shop_id = f.shop_id
        AND f.country_code = 'PH'
        AND f.is_test_shop = 0
    LEFT JOIN Compile_Data g  
        ON a.order_no = g.order_no
        AND g.is_test_order = 0
    WHERE a.pt = TO_CHAR(CURRENT_DATE() - 1, 'yyyymmdd')
)
SELECT 
    order_no,
    loan_no,
    loan_time,
    loan_status,
    customer_name,
    customer_type,
    mobile_no,
    email,
    occupation,
    address,
    area_name,
    city_name,
    state_name,
    agent_id,
    agent_Identity,
    agent_name,
    agent_phone,
    agent_email,
    agent_street_address,
    agent_state_name,
    agent_area_name,
    dealer_id,
    dealer_name,
    dealer_phone,
    dealer_email,
    dealer_street_address,
    dealer_area_name,
    dealer_state_name,
    shop_id,
    shop_name,
    Shop_State,
    Shop_Area,
    Shop_City,
    Shop_Street,
    contact_relationsShip,
    contact_fullName,
    contact_mobileNo,
    Work_Contact,
    WorkContactMobileNo,
    CASE
        WHEN has_active_overdue = 1
        THEN DATEDIFF(CURRENT_DATE(), CAST(earliest_overdue_date AS DATE), 'dd')
        ELSE 0
    END AS latest_overdue_day,
    -- Stage = the FIRST installment still in active overdue (status 2).
    -- A customer who never paid is FPD (term 1 still overdue), even if later
    -- terms are also overdue. Settled-late installments (status 4) are skipped.
    CASE
        WHEN has_active_overdue = 1 AND earliest_overdue_term = 1 THEN 'FPD'
        WHEN has_active_overdue = 1 AND earliest_overdue_term = 2 THEN 'SPD'
        WHEN has_active_overdue = 1 AND earliest_overdue_term >= 3 THEN 'TPD'
        ELSE 'Not Overdue'
    END AS current_status,
    earliest_overdue_term,
    brand,
    Phone_Model,
    sku_model,
    mobile_price,
    bd_phone_lock_trigger_no,
    device_locked,
    CASE
        WHEN device_locked = 0 THEN 'Not Locked'
        WHEN device_locked = 1 THEN 'Locked'
        ELSE 'Unknown'
    END AS phone_lock_status,
    Application_time,
    gmt_modified,
    gmt_created1,
    gmt_modified1,
    start_date
FROM ranked_bills
WHERE rn = 1
--QUALIFY CEIL(ROW_NUMBER() OVER (ORDER BY provider_subject_no) / 9999.0) = 2
ORDER BY order_no
LIMIT 1000;
