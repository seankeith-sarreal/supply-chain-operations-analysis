
-- ============================================================
-- Phase 3 - Task 17: Standardize Categorical Values
-- Table: staging.orders
-- Column: order_status
-- ============================================================

-- Objective: Map equivalent current and legacy categories.
-- Rules: Normalize case and whitespace, preserve distinct
-- business meanings and unexpected values, and retain raw data.


-- ============================================================
-- Part 1: Formatting Standardization and Category Profiling
-- ============================================================

WITH order_status_formatting AS (
    SELECT
        order_id,
        order_status AS original_order_status,
        LOWER(TRIM(order_status)) AS formatted_order_status
    FROM staging.orders
)

SELECT
    COUNT(*) AS row_count,
    formatted_order_status
FROM order_status_formatting
GROUP BY formatted_order_status
ORDER BY row_count DESC;

-- Verified: 8 formatted categories; legacy values remain after formatting.
-- 498,993 current + 2,007 legacy = 501,000 reported order rows.
-- Legacy values account for 0.40% of the reported total.
-- Original validation used COUNT(order_id), which excludes NULL IDs;
-- results for the revised COUNT(*) query were not supplied.


-- ============================================================
-- Part 2: Categorical Standardization and Sample Inspection
-- ============================================================

WITH order_status_formatting AS (
    SELECT
        order_id,
        order_status AS original_order_status,
        LOWER(TRIM(order_status)) AS formatted_order_status
    FROM staging.orders
),

order_status_standardization AS (
    SELECT
        order_id,
        original_order_status,
        formatted_order_status,
        CASE
            WHEN formatted_order_status IN
                ('delivered', 'legacy:delivered')
                THEN 'Delivered'
            WHEN formatted_order_status IN
                ('completed', 'legacy:completed')
                THEN 'Completed'
            WHEN formatted_order_status IN
                ('cancelled', 'legacy:cancelled')
                THEN 'Cancelled'
            WHEN formatted_order_status IN
                ('partially cancelled', 'legacy:partially cancelled')
                THEN 'Partially Cancelled'
            ELSE formatted_order_status
        END AS standardized_order_status
    FROM order_status_formatting
)

SELECT
    order_id,
    original_order_status,
    formatted_order_status,
    standardized_order_status
FROM order_status_standardization
WHERE formatted_order_status LIKE 'legacy:%'
ORDER BY order_id
LIMIT 20;

-- Verified: 9 legacy:delivered + 11 legacy:completed = 20 sampled rows,
-- all mapped to Delivered or Completed as expected.
-- Cancelled and Partially Cancelled variants were not sampled.


-- ============================================================
-- Part 3: Full-Table Validation and Reconciliation
-- ============================================================

WITH order_status_formatting AS (
    SELECT
        order_id,
        order_status AS original_order_status,
        LOWER(TRIM(order_status)) AS formatted_order_status
    FROM staging.orders
),

order_status_standardization AS (
    SELECT
        order_id,
        original_order_status,
        formatted_order_status,
        CASE
            WHEN formatted_order_status IN
                ('delivered', 'legacy:delivered')
                THEN 'Delivered'
            WHEN formatted_order_status IN
                ('completed', 'legacy:completed')
                THEN 'Completed'
            WHEN formatted_order_status IN
                ('cancelled', 'legacy:cancelled')
                THEN 'Cancelled'
            WHEN formatted_order_status IN
                ('partially cancelled', 'legacy:partially cancelled')
                THEN 'Partially Cancelled'
            ELSE formatted_order_status
        END AS standardized_order_status
    FROM order_status_formatting
)

SELECT
    COUNT(*) AS row_count,
    standardized_order_status
FROM order_status_standardization
GROUP BY standardized_order_status
ORDER BY row_count DESC;

-- Verified category reconciliation (current + legacy = standardized):
-- Delivered: 264,754 + 1,052 = 265,806.
-- Completed: 218,941 + 888 = 219,829.
-- Cancelled: 9,074 + 41 = 9,115.
-- Partially Cancelled: 6,224 + 26 = 6,250.
-- 498,993 + 2,007 = 501,000 reported rows across 4 standardized categories,
-- reduced from 8 formatted categories; no other or NULL statuses reported.
-- Counts describe staging rows, not unique orders; see the Part 1 count limitation.
-- Documented source: inject_issues.py (lines 12, 30, 84) adds legacy
-- prefixes to valid categories without changing their business meanings.

-- ============================================================
-- Phase 3 - Task 17: Standardize Categorical Values
-- Table: staging.shipments
-- Column: carrier_name
-- ============================================================

-- Objective: Map equivalent current and legacy carrier names.
-- Rules: Normalize case and whitespace, preserve distinct
-- business meanings and unexpected values, and retain raw data.


-- ============================================================
-- Part 1: Formatting Standardization and Category Profiling
-- ============================================================

WITH carrier_name_formatting AS (
    SELECT
        shipment_id,
        carrier_name AS original_carrier_name,
        LOWER(TRIM(carrier_name)) AS formatted_carrier_name
    FROM staging.shipments
)

SELECT
    COUNT(*) AS row_count,
    formatted_carrier_name
FROM carrier_name_formatting
GROUP BY formatted_carrier_name
ORDER BY row_count DESC;

-- Verified: 11 current + 11 corresponding legacy = 22 formatted categories.
-- 286,049 current + 1,142 legacy = 287,191 shipment staging rows.
-- Legacy values account for 0.40% of rows; no NULL or blank names.


-- ============================================================
-- Part 2: Categorical Standardization and Sample Inspection
-- ============================================================

WITH carrier_name_formatting AS (
    SELECT
        shipment_id,
        carrier_name AS original_carrier_name,
        LOWER(TRIM(carrier_name)) AS formatted_carrier_name
    FROM staging.shipments
),

carrier_name_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('fedex', 'FedEx'),
            ('ups', 'UPS'),
            ('usps', 'USPS'),
            ('estes', 'Estes'),
            ('xpo', 'XPO'),
            ('old dominion', 'Old Dominion'),
            ('regional parcel', 'Regional Parcel'),
            ('hearth delivery', 'Hearth Delivery'),
            ('regional freight', 'Regional Freight'),
            ('roomside logistics', 'Roomside Logistics'),
            ('artisan home delivery','Artisan Home Delivery')
    ) AS mapping(carrier_key, canonical_carrier_name)
),

carrier_name_standardization AS (
    SELECT
        f.shipment_id,
        f.original_carrier_name,
        f.formatted_carrier_name,
        COALESCE(
            m.canonical_carrier_name,
            f.formatted_carrier_name
        ) AS standardized_carrier_name
    FROM carrier_name_formatting AS f
    LEFT JOIN carrier_name_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_carrier_name, '^legacy:', ''
        ) = m.carrier_key
)

SELECT
    shipment_id,
    original_carrier_name,
    formatted_carrier_name,
    standardized_carrier_name
FROM carrier_name_standardization
WHERE formatted_carrier_name LIKE 'legacy:%'
ORDER BY shipment_id
LIMIT 20;

-- Verified: 20 sampled legacy rows mapped to the expected carrier names:
-- FedEx = 6, UPS = 6, USPS = 4, Old Dominion = 2,
-- XPO = 1, Regional Parcel = 1; 6 + 6 + 4 + 2 + 1 + 1 = 20.


-- ============================================================
-- Part 3: Full-Table Validation and Reconciliation
-- ============================================================

WITH carrier_name_formatting AS (
    SELECT
        shipment_id,
        carrier_name AS original_carrier_name,
        LOWER(TRIM(carrier_name)) AS formatted_carrier_name
    FROM staging.shipments
),

carrier_name_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('fedex', 'FedEx'),
            ('ups', 'UPS'),
            ('usps', 'USPS'),
            ('estes', 'Estes'),
            ('xpo', 'XPO'),
            ('old dominion', 'Old Dominion'),
            ('regional parcel', 'Regional Parcel'),
            ('hearth delivery', 'Hearth Delivery'),
            ('regional freight', 'Regional Freight'),
            ('roomside logistics', 'Roomside Logistics'),
            ('artisan home delivery','Artisan Home Delivery')
    ) AS mapping(carrier_key, canonical_carrier_name)
),

carrier_name_standardization AS (
    SELECT
        f.shipment_id,
        f.original_carrier_name,
        f.formatted_carrier_name,
        COALESCE(
            m.canonical_carrier_name,
            f.formatted_carrier_name
        ) AS standardized_carrier_name
    FROM carrier_name_formatting AS f
    LEFT JOIN carrier_name_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_carrier_name, '^legacy:', ''
        ) = m.carrier_key
)

SELECT
    COUNT(*) AS row_count,
    standardized_carrier_name
FROM carrier_name_standardization
GROUP BY standardized_carrier_name
ORDER BY row_count DESC;

-- Verified category reconciliation (current + legacy = standardized):
-- UPS: 92,771 + 381 = 93,152.
-- FedEx: 71,960 + 286 = 72,246.
-- USPS: 24,754 + 101 = 24,855.
-- Old Dominion: 20,523 + 86 = 20,609.
-- XPO: 17,691 + 60 = 17,751.
-- Regional Parcel: 16,615 + 58 = 16,673.
-- Estes: 11,728 + 51 = 11,779.
-- Hearth Delivery: 9,631 + 42 = 9,673.
-- Regional Freight: 8,929 + 40 = 8,969.
-- Roomside Logistics: 7,358 + 23 = 7,381.
-- Artisan Home Delivery: 4,089 + 14 = 4,103.
-- 286,049 + 1,142 = 287,191 rows across 11 standardized categories,
-- reduced from 22 formatted categories.
-- Counts describe staging rows, not necessarily unique shipments.

WITH carrier_name_formatting AS (
    SELECT
        shipment_id,
        carrier_name AS original_carrier_name,
        LOWER(TRIM(carrier_name)) AS formatted_carrier_name
    FROM staging.shipments
),

carrier_name_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('fedex', 'FedEx'),
            ('ups', 'UPS'),
            ('usps', 'USPS'),
            ('estes', 'Estes'),
            ('xpo', 'XPO'),
            ('old dominion', 'Old Dominion'),
            ('regional parcel', 'Regional Parcel'),
            ('hearth delivery', 'Hearth Delivery'),
            ('regional freight', 'Regional Freight'),
            ('roomside logistics', 'Roomside Logistics'),
            ('artisan home delivery','Artisan Home Delivery')
    ) AS mapping(carrier_key, canonical_carrier_name)
),

carrier_name_standardization AS (
    SELECT
        f.shipment_id,
        f.original_carrier_name,
        f.formatted_carrier_name,
        COALESCE(
            m.canonical_carrier_name,
            f.formatted_carrier_name
        ) AS standardized_carrier_name
    FROM carrier_name_formatting AS f
    LEFT JOIN carrier_name_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_carrier_name, '^legacy:', ''
        ) = m.carrier_key
)

SELECT
    (
        SELECT COUNT(*)
        FROM carrier_name_formatting
    ) AS total_shipment_rows,
    COUNT(*) AS standardized_shipment_rows,
    (
        SELECT COUNT(*) - COUNT(DISTINCT carrier_key)
        FROM carrier_name_mapping
    ) AS duplicate_mapping_key_rows,
    COUNT(*) FILTER (
        WHERE standardized_carrier_name LIKE 'legacy:%'
    ) AS remaining_legacy_rows,
    COUNT(*) FILTER (
        WHERE standardized_carrier_name IS NULL
    ) AS null_carrier_rows,
    COUNT(*) FILTER (
        WHERE standardized_carrier_name = ''
    ) AS blank_carrier_rows
FROM carrier_name_standardization;

-- Verified: 287,191 original and standardized shipment rows.
-- All 11 mapping keys are unique; the LEFT JOIN retains each input row once.
-- No remaining legacy, NULL, or blank carrier names.

SELECT
    TRIM(carrier_name) AS original_carrier_name,
    COUNT(*) AS row_count
FROM staging.shipments
WHERE LOWER(TRIM(carrier_name)) NOT LIKE 'legacy:%'
GROUP BY TRIM(carrier_name)
ORDER BY LOWER(TRIM(carrier_name)), row_count DESC;

-- Verified: 284,532 canonical + 1,517 alternative uppercase values
-- = 286,049 non-legacy carrier rows (99.47% and 0.53%, respectively).
-- All 11 canonical names match the dominant capitalization in their categories.
-- Naming is supported by the observed non-legacy frequency distribution;
-- original generator carrier definitions were not verified.