-- =============================================================================
-- shop_activity_check.sql
-- Lists every PH shop with its name / region / state / area / city AND its
-- latest application activity, so you can verify which shops are still active.
--
-- Sources (same as Basic_query_lookup):
--   pb_ods_multination.ods_loan_data_bnpl_ph_offline_collect_data_df  (applications)
--   pb_cdm.dim_dist_inst_partner_shop_df                              (shop master)
--
-- Region  = dealer_state_name   (e.g. "Region IV-A (CALABARZON)")
-- State   = state_name          (province)
-- Area    = area_name           (e.g. "Cavite")
-- City    = lga_name
--
-- "Latest application" = MAX(gmt_created) per shop from yesterday's snapshot
-- (the ODS table is a daily full snapshot, so yesterday's partition already
-- contains every application up to yesterday).
--
-- Activity threshold is 30 days below — adjust if you want a different window.
-- =============================================================================

WITH latest_apps AS (
    SELECT
        a.shop_id,
        COUNT(DISTINCT a.order_no) AS total_apps,
        MAX(a.gmt_created)         AS latest_application_time,
        MAX(a.loan_time)           AS latest_loan_time
    FROM pb_ods_multination.ods_loan_data_bnpl_ph_offline_collect_data_df a
    WHERE a.pt = TO_CHAR(CURRENT_DATE() - 1, 'yyyymmdd')
      AND a.shop_id IS NOT NULL
    GROUP BY a.shop_id
),
shop AS (
    -- dim_dist_inst_partner_shop_df keeps multiple version rows per shop_id;
    -- keep only the latest (most recently modified) so each shop appears once.
    SELECT
        shop_id,
        shop_name,
        dealer_state_name,
        state_name,
        area_name,
        lga_name,
        street_address_no,
        status
    FROM (
        SELECT
            shop_id,
            shop_name,
            dealer_state_name,
            state_name,
            area_name,
            lga_name,
            street_address_no,
            status,
            ROW_NUMBER() OVER (
                PARTITION BY shop_id
                ORDER BY gmt_modified DESC
            ) AS rn
        FROM pb_cdm.dim_dist_inst_partner_shop_df
        WHERE country_code = 'PH'
          AND is_test_shop = 0
    ) t
    WHERE rn = 1
)
SELECT
    f.shop_id,
    f.shop_name,
    f.dealer_state_name                                AS region,
    f.state_name                                       AS state,
    f.area_name                                        AS area,
    f.lga_name                                         AS city,
    f.street_address_no                                AS street_address,
    f.status                                           AS shop_status,
    COALESCE(la.total_apps, 0)                         AS total_apps,
    la.latest_application_time                         AS latest_application_time,
    la.latest_loan_time                                AS latest_loan_time,
    CASE
        WHEN la.latest_application_time IS NULL
            THEN 'No application in latest snapshot'
        WHEN DATEDIFF(CURRENT_DATE(), CAST(la.latest_application_time AS DATE), 'dd') <= 30
            THEN 'Active'
        ELSE 'Inactive (30+ days since last application)'
    END                                                AS activity
FROM shop f
LEFT JOIN latest_apps la
    ON f.shop_id = la.shop_id
ORDER BY la.latest_application_time DESC, f.shop_name;
