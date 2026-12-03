-- odps sql
--********************************************************************--
--author:richmond
--create time:2026-10-22
--purpose: Daily approval/rejection rate by region -> shop area -> shop
--********************************************************************--

WITH Daily_Application AS (
    SELECT
        CAST(a.gmt_created AS DATE) AS Application_time,
        c.dealer_state_name AS Region,
        c.shop_area_name,
        c.shop_name,
        COUNT(DISTINCT a.order_no) AS Total_Application_Processed,
        COUNT(DISTINCT CASE WHEN a.loan_status = '1' THEN a.order_no END) AS Approved_Application,
        COUNT(DISTINCT CASE WHEN a.loan_status = '0' THEN a.order_no END) AS Rejected_Application
    FROM pb_ods_multination.ods_loan_data_bnpl_ph_offline_collect_data_df a
    INNER JOIN tb_bidata.dwd_ph_fenqi c
        ON a.order_no = c.order_no
        AND c.is_test_order = 0
        AND c.country_code = 'PH'
        AND c.dealer_state_name IS NOT NULL
    WHERE a.pt = TO_CHAR(DATEADD(GETDATE(), -1, 'dd'), 'yyyymmdd')   -- yesterday's partition
    -- For a date range instead of yesterday only, replace the line above with:
    --   a.pt BETWEEN TO_CHAR(DATEADD(GETDATE(), -10, 'dd'), 'yyyymmdd')
    --        AND     TO_CHAR(DATEADD(GETDATE(), -1,  'dd'), 'yyyymmdd')
    GROUP BY CAST(a.gmt_created AS DATE), c.dealer_state_name, c.shop_area_name, c.shop_name
)
SELECT
    Application_time,
    Region,
    shop_area_name,
    shop_name,
    Total_Application_Processed,
    Approved_Application,
    Rejected_Application,
    ROUND(CASE WHEN Total_Application_Processed = 0 THEN 0
               ELSE Approved_Application * 100.0 / Total_Application_Processed END, 2) AS Approval_Rate,
    ROUND(CASE WHEN Total_Application_Processed = 0 THEN 0
               ELSE Rejected_Application * 100.0 / Total_Application_Processed END, 2) AS Rejection_Rate
FROM Daily_Application
ORDER BY Application_time, Region, shop_area_name, shop_name;
