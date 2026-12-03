-- odps sql
--********************************************************************--
--author:richmond
--create time:2026-10-22
--purpose: 24h application velocity checker (anti-fraud)
--entity:  order_no -> how many records the same order produced in 24h
--         (detects duplicate / resubmitted applications)
--note:    no hard threshold yet -- review counts manually first.
--         To check velocity per applicant, swap the grouped column below
--         to a.card_no / a.mobile / a.id_no (one-line change).
--********************************************************************--

SELECT
    a.order_no,                                    -- <-- swap to a.card_no / a.mobile / a.id_no
    COUNT(*)                    AS rec_cnt_24h,    -- records for this entity in the window
    COUNT(DISTINCT a.order_no)  AS distinct_orders,-- =1 when grouping by order_no; useful when swapped
    MIN(a.gmt_created)          AS first_app_time,
    MAX(a.gmt_created)          AS last_app_time,
    SUM(CASE WHEN a.loan_status = '1' THEN 1 ELSE 0 END) AS approved_cnt,
    SUM(CASE WHEN a.loan_status = '0' THEN 1 ELSE 0 END) AS rejected_cnt
FROM pb_ods_multination.ods_loan_data_bnpl_ph_offline_collect_data_df a
WHERE a.pt >= TO_CHAR(DATEADD(GETDATE(), -1, 'dd'), 'yyyymmdd')  -- covers 24h across 2 partitions
  AND a.gmt_created >= DATEADD(GETDATE(), -24, 'hh')             -- trailing 24 hours
GROUP BY a.order_no
-- Uncomment once you settle on a threshold, e.g. flag entities with 3+ hits:
-- HAVING COUNT(*) >= 3
ORDER BY rec_cnt_24h DESC, last_app_time DESC;
