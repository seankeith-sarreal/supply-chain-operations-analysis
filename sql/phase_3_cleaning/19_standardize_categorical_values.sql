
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
            ('artisan home delivery', 'Artisan Home Delivery')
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
-- Estes, Hearth Delivery, Regional Freight, Roomside Logistics,
-- and Artisan Home Delivery were not represented in this sample.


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
            ('artisan home delivery', 'Artisan Home Delivery')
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
            ('artisan home delivery', 'Artisan Home Delivery')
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


-- ============================================================
-- Phase 3 - Task 17: Standardize Categorical Values
-- Table: staging.shipments
-- Column: shipment_status
-- ============================================================

-- Objective: Map equivalent current and legacy shipment statuses.
-- Rules: Normalize case and whitespace, preserve distinct
-- business meanings and unexpected values, and retain raw data.


-- ============================================================
-- Part 1: Formatting Standardization and Category Profiling
-- ============================================================


WITH shipment_status_formatting AS (
    SELECT
        shipment_id,
        shipment_status AS original_shipment_status,
        LOWER(TRIM(shipment_status)) AS formatted_shipment_status
    FROM staging.shipments
)

SELECT
    COUNT(*) AS row_count,
    formatted_shipment_status
FROM shipment_status_formatting
GROUP BY formatted_shipment_status
ORDER BY row_count DESC;

-- Verified: 287,191 total shipment staging rows.
-- Two distinct formatted categories:
-- delivered = 286,036
-- legacy:delivered = 1,155 (0.40%)
-- 286,036 + 1,155 = 287,191 total shipment rows.
-- 0 NULL or blank shipment statuses.
-- legacy:delivered has a corresponding current category.

-- ============================================================
-- Part 2: Categorical Standardization and Sample Inspection
-- ============================================================

WITH shipment_status_formatting AS (
    SELECT
        shipment_id,
        shipment_status AS original_shipment_status,
        LOWER(TRIM(shipment_status)) AS formatted_shipment_status
    FROM staging.shipments
),

shipment_status_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('delivered', 'Delivered')
    ) AS mapping(status_key, canonical_status_name)
),

shipment_status_standardization AS (
    SELECT
        f.shipment_id,
        f.original_shipment_status,
        f.formatted_shipment_status,
        COALESCE(
            m.canonical_status_name,
            f.formatted_shipment_status
        ) AS standardized_shipment_status
    FROM shipment_status_formatting AS f
    LEFT JOIN shipment_status_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_shipment_status, '^legacy:', ''
        ) = m.status_key
)

SELECT
    shipment_id,
    original_shipment_status,
    formatted_shipment_status,
    standardized_shipment_status
FROM shipment_status_standardization
WHERE formatted_shipment_status LIKE 'legacy:%'
ORDER BY shipment_id
LIMIT 20;

-- Verified: 20/20 sampled legacy rows correctly standardized.
-- legacy:delivered -> Delivered = 20 rows.
-- Sample covers the only identified legacy category.

-- ============================================================
-- Part 3: Full-Table Validation and Reconciliation
-- ============================================================

WITH shipment_status_formatting AS (
    SELECT
        shipment_id,
        shipment_status AS original_shipment_status,
        LOWER(TRIM(shipment_status)) AS formatted_shipment_status
    FROM staging.shipments
),

shipment_status_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('delivered', 'Delivered')
    ) AS mapping(status_key, canonical_status_name)
),

shipment_status_standardization AS (
    SELECT
        f.shipment_id,
        f.original_shipment_status,
        f.formatted_shipment_status,
        COALESCE(
            m.canonical_status_name,
            f.formatted_shipment_status
        ) AS standardized_shipment_status
    FROM shipment_status_formatting AS f
    LEFT JOIN shipment_status_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_shipment_status, '^legacy:', ''
        ) = m.status_key
)

SELECT
    COUNT(*) AS row_count,
    standardized_shipment_status
FROM shipment_status_standardization
GROUP BY standardized_shipment_status
ORDER BY row_count DESC;


-- Verified: Delivered = 286,036 + 1,155 = 287,191 rows.
-- Distinct formatted categories reduced from 2 to 1.
-- All 1,155 legacy rows standardized to Delivered.
-- 0 remaining legacy, NULL, or blank shipment statuses.
-- Standardized frequencies reconcile to all 287,191
-- shipment staging rows.
-- Counts describe staging rows, not necessarily unique shipments.


WITH shipment_status_formatting AS (
    SELECT
        shipment_id,
        shipment_status AS original_shipment_status,
        LOWER(TRIM(shipment_status)) AS formatted_shipment_status
    FROM staging.shipments
),

shipment_status_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('delivered', 'Delivered')
    ) AS mapping(status_key, canonical_status_name)
),

shipment_status_standardization AS (
    SELECT
        f.shipment_id,
        f.original_shipment_status,
        f.formatted_shipment_status,
        COALESCE(
            m.canonical_status_name,
            f.formatted_shipment_status
        ) AS standardized_shipment_status
    FROM shipment_status_formatting AS f
    LEFT JOIN shipment_status_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_shipment_status, '^legacy:', ''
        ) = m.status_key
)

SELECT
    (
        SELECT COUNT(*)
        FROM shipment_status_formatting
    ) AS total_shipment_rows,
    COUNT(*) AS standardized_shipment_rows,
    (
        SELECT COUNT(*) - COUNT(DISTINCT status_key)
        FROM shipment_status_mapping
    ) AS duplicate_mapping_key_rows,
    COUNT(*) FILTER (
        WHERE standardized_shipment_status LIKE 'legacy:%'
    ) AS remaining_legacy_rows,
    COUNT(*) FILTER (
        WHERE standardized_shipment_status IS NULL
    ) AS null_shipment_status_rows,
    COUNT(*) FILTER (
        WHERE standardized_shipment_status = ''
    ) AS blank_shipment_status_rows
FROM shipment_status_standardization;

-- Verified: 287,191 original and standardized shipment rows.
-- 0 duplicate mapping keys.
-- 0 remaining legacy, NULL, or blank shipment statuses.
-- No rows lost or multiplied during standardization.
-- Row retention: 100%.

SELECT
    TRIM(shipment_status) AS original_shipment_status,
    COUNT(*) AS row_count
FROM staging.shipments
WHERE LOWER(TRIM(shipment_status)) NOT LIKE 'legacy:%'
GROUP BY TRIM(shipment_status)
ORDER BY row_count DESC;

-- Verified: 286,036 non-legacy shipment rows.
-- Delivered = 283,050 (98.96%).
-- DELIVERED = 2,986 (1.04%).
-- 283,050 + 2,986 = 286,036 non-legacy rows,
-- exactly matching the Part 1 control total.
-- Delivered is the dominant capitalization and supports
-- its selection as the canonical shipment status.
-- Naming is supported by the observed non-legacy frequency distribution;
-- original generator shipment-status definitions were not verified.

-- ============================================================
-- Phase 3 - Task 17: Standardize Categorical Values
-- Table: staging.order_items
-- Column: order_item_status
-- ============================================================

-- ============================================================
-- Part 1: Formatting Standardization and Category Profiling
-- ============================================================

SELECT
    column_name
FROM information_schema.columns
WHERE table_schema = 'staging'
    AND table_name = 'order_items'
ORDER BY ordinal_position;

-- @block Count Formated Order Item Statuses
WITH order_item_status_formatting AS (
    SELECT
        order_item_id,
        order_item_status AS original_order_item_status,
        LOWER(TRIM(order_item_status)) AS formatted_order_item_status
    FROM staging.order_items
)

SELECT
    COUNT(*) AS row_count,
    formatted_order_item_status
FROM order_item_status_formatting
GROUP BY formatted_order_item_status
ORDER BY row_count DESC;

-- Verified: 874,891 total order-item staging rows.
-- Six distinct formatted categories:
-- 3 current and 3 legacy categories.
-- 871,396 current + 3,495 legacy = 874,891 rows.
-- Legacy values account for 0.40% of total rows.
-- 0 NULL or blank order-item statuses.
-- All three legacy categories have corresponding
-- current categories.

-- ============================================================
-- Part 2 — Standardization and sample inspection
-- ============================================================

-- @block Order Item Status Standardization and sample inspection
WITH order_item_status_formatting AS (
    SELECT
        order_item_id,
        order_item_status AS original_order_item_status,
        LOWER(TRIM(order_item_status)) AS formatted_order_item_status
    FROM staging.order_items
),

order_item_status_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('delivered', 'Delivered'),
            ('completed', 'Completed'),
            ('cancelled', 'Cancelled')
    ) mapping(status_key, canonical_status_name)
),

order_item_status_standardization AS (
    SELECT
        f.order_item_id,
        f.original_order_item_status,
        f.formatted_order_item_status,
        COALESCE(
            m.canonical_status_name,
            f.formatted_order_item_status
        ) AS standardized_order_item_status
    FROM order_item_status_formatting AS f
    LEFT JOIN order_item_status_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_order_item_status, '^legacy:', ''
        ) = m.status_key
)

SELECT
    order_item_id,
    original_order_item_status,
    formatted_order_item_status,
    standardized_order_item_status
FROM order_item_status_standardization
WHERE formatted_order_item_status LIKE 'legacy:%'
ORDER BY order_item_id
LIMIT 20;


-- Verified: 20/20 sampled legacy rows correctly standardized.
-- legacy:delivered -> Delivered = 10 rows.
-- legacy:completed -> Completed = 10 rows.
-- Sample covers 2 of 3 identified legacy categories.
-- legacy:cancelled was not represented in the sample.

-- ============================================================
-- Part 3: Full-Table Validation and Reconciliation
-- ============================================================

-- @block Order Item Status Full-Table Validation and Reconciliation
WITH order_item_status_formatting AS (
    SELECT
        order_item_id,
        order_item_status AS original_order_item_status,
        LOWER(TRIM(order_item_status)) AS formatted_order_item_status
    FROM staging.order_items
),

order_item_status_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('delivered', 'Delivered'),
            ('completed', 'Completed'),
            ('cancelled', 'Cancelled')
    ) mapping(status_key, canonical_status_name)
),

order_item_status_standardization AS (
    SELECT
        f.order_item_id,
        f.original_order_item_status,
        f.formatted_order_item_status,
        COALESCE(
            m.canonical_status_name,
            f.formatted_order_item_status
        ) AS standardized_order_item_status
    FROM order_item_status_formatting AS f
    LEFT JOIN order_item_status_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_order_item_status, '^legacy:', ''
        ) = m.status_key
)

SELECT
    COUNT(*) AS row_count,
    standardized_order_item_status
FROM order_item_status_standardization
GROUP BY standardized_order_item_status
ORDER BY row_count DESC;

-- Verified: Delivered = 466,849 + 1,853 = 468,702 rows.
-- Completed = 383,220 + 1,544 = 384,764 rows.
-- Cancelled = 21,327 + 98 = 21,425 rows.
-- Distinct formatted categories reduced from 6 to 3.
-- All 3,495 legacy rows accounted for in canonical categories.
-- 0 remaining legacy, NULL, or blank order-item statuses.
-- Standardized frequencies reconcile to all 874,891
-- order-item staging rows.

-- @block Order Item Status Supplementary Integrity Validation
WITH order_item_status_formatting AS (
    SELECT
        order_item_id,
        order_item_status AS original_order_item_status,
        LOWER(TRIM(order_item_status)) AS formatted_order_item_status
    FROM staging.order_items
),

order_item_status_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('delivered', 'Delivered'),
            ('completed', 'Completed'),
            ('cancelled', 'Cancelled')
    ) mapping(status_key, canonical_status_name)
),

order_item_status_standardization AS (
    SELECT
        f.order_item_id,
        f.original_order_item_status,
        f.formatted_order_item_status,
        COALESCE(
            m.canonical_status_name,
            f.formatted_order_item_status
        ) AS standardized_order_item_status
    FROM order_item_status_formatting AS f
    LEFT JOIN order_item_status_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_order_item_status, '^legacy:', ''
        ) = m.status_key
)

SELECT
    (
        SELECT COUNT(*)
        FROM order_item_status_formatting
    ) AS total_order_item_rows,
    COUNT(*) AS standardized_order_item_rows,
    (
        SELECT COUNT(*) - COUNT(DISTINCT status_key)
        FROM order_item_status_mapping
    ) AS duplicate_mapping_key_rows,
    COUNT(*) FILTER (
        WHERE standardized_order_item_status LIKE 'legacy:%'
    ) AS remaining_legacy_rows,
    COUNT(*) FILTER (
        WHERE standardized_order_item_status IS NULL
    ) AS null_order_item_status_rows,
    COUNT(*) FILTER (
        WHERE standardized_order_item_status = ''
    ) AS blank_order_item_status_rows
FROM order_item_status_standardization

-- Verified: 874,891 original and standardized order-item rows.
-- 0 duplicate mapping keys.
-- 0 remaining legacy, NULL, or blank order-item statuses.
-- No rows lost or multiplied during standardization.
-- Row retention: 100%.

-- @block Order Item Status Business Mapping Confirmation
SELECT
    COUNT(*) AS row_count,
    TRIM(order_item_status) AS original_order_item_status
FROM staging.order_items
WHERE LOWER(TRIM(order_item_status)) NOT LIKE 'legacy:%'
GROUP BY original_order_item_status
ORDER BY row_count DESC;

-- Verified: 871,396 non-legacy order-item rows.
-- Delivered = 461,132; DELIVERED = 5,717.
-- Completed = 378,628; COMPLETED = 4,592.
-- Cancelled = 21,065; CANCELLED = 262.
-- 860,825 canonical + 10,571 uppercase = 871,396 rows,
-- exactly matching the Part 1 non-legacy control total.
-- Canonical capitalization accounts for 98.79% of rows.
-- Naming is supported by the observed non-legacy frequency
-- distribution; original generator definitions were not verified.

-- ============================================================
-- Phase 3 - Task 17: Standardize Categorical Values
-- Table: staging.order_items
-- Column: discount_type
-- ============================================================

-- ============================================================
-- Part 1: Formatting Standardization and Category Profiling
-- ============================================================


-- @block Discount Type Formatting
WITH discount_type_formatting AS (
    SELECT
        order_item_id,
        discount_type AS original_discount_type,
        LOWER(TRIM(discount_type)) AS formatted_discount_type
    FROM staging.order_items
)

SELECT
    COUNT(*) AS row_count,
    formatted_discount_type
FROM discount_type_formatting
GROUP BY formatted_discount_type
ORDER BY row_count DESC;

-- Verified: 874,891 total order-item staging rows.
-- Twelve distinct formatted discount categories:
-- 6 current and 6 legacy categories.
-- 871,387 current + 3,504 legacy = 874,891 rows.
-- Legacy values account for 0.40% of total rows.
-- 0 NULL or blank discount types.
-- All six legacy categories have corresponding
-- current categories.
-- None and legacy:none account for 594,391 rows.

-- ============================================================
-- Part 2 — Standardization and sample inspection
-- ============================================================

-- @block Discount Type Standardization
WITH discount_type_formatting AS (
    SELECT
        order_item_id,
        discount_type AS original_discount_type,
        LOWER(TRIM(discount_type)) AS formatted_discount_type
    FROM staging.order_items
),

discount_type_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('none', 'None'),
            ('seasonal sale', 'Seasonal Sale'),
            ('category promotion', 'Category Promotion'),
            ('coupon', 'Coupon'),
            ('clearance', 'Clearance'),
            ('product-specific', 'Product-Specific')
    ) AS mapping(type_key, canonical_type_key)
),

discount_type_standardization AS (
    SELECT
        f.order_item_id,
        f.original_discount_type,
        f.formatted_discount_type,
        COALESCE(
            m.canonical_type_key,
            f.formatted_discount_type
        ) AS standardized_discount_type
    FROM discount_type_formatting AS f
    LEFT JOIN discount_type_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_discount_type, '^legacy:', ''
            ) = m.type_key
)

SELECT
    order_item_id,
    original_discount_type,
    formatted_discount_type,
    standardized_discount_type
FROM discount_type_standardization
WHERE formatted_discount_type LIKE 'legacy:%'
ORDER BY order_item_id
LIMIT 20;

-- Verified: 20/20 sampled legacy rows correctly standardized.
-- legacy:none -> None = 16 rows.
-- legacy:category promotion -> Category Promotion = 2 rows.
-- legacy:coupon -> Coupon = 2 rows.
-- Sample covers 3 of 6 identified legacy categories.
-- Seasonal Sale, Clearance, and Product-Specific
-- were not represented in the sample.

-- ============================================================
-- Part 3: Full-Table Validation and Reconciliation
-- ============================================================

-- @block Discount Type Validation and Reconciliation
WITH discount_type_formatting AS (
    SELECT
        order_item_id,
        discount_type AS original_discount_type,
        LOWER(TRIM(discount_type)) AS formatted_discount_type
    FROM staging.order_items
),

discount_type_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('none', 'None'),
            ('seasonal sale', 'Seasonal Sale'),
            ('category promotion', 'Category Promotion'),
            ('coupon', 'Coupon'),
            ('clearance', 'Clearance'),
            ('product-specific', 'Product-Specific')
    ) AS mapping(type_key, canonical_type_key)
),

discount_type_standardization AS (
    SELECT
        f.order_item_id,
        f.original_discount_type,
        f.formatted_discount_type,
        COALESCE(
            m.canonical_type_key,
            f.formatted_discount_type
        ) AS standardized_discount_type
    FROM discount_type_formatting AS f
    LEFT JOIN discount_type_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_discount_type, '^legacy:', ''
            ) = m.type_key
)

SELECT
    COUNT(*) as row_count,
    standardized_discount_type
FROM discount_type_standardization
GROUP BY standardized_discount_type
ORDER BY row_count DESC;

-- Verified: None = 592,020 + 2,371 = 594,391 rows.
-- Seasonal Sale = 95,956 + 409 = 96,365 rows.
-- Category Promotion = 82,520 + 321 = 82,841 rows.
-- Coupon = 76,883 + 296 = 77,179 rows.
-- Clearance = 19,103 + 80 = 19,183 rows.
-- Product-Specific = 4,905 + 27 = 4,932 rows.
-- Distinct formatted categories reduced from 12 to 6.
-- All 3,504 legacy rows accounted for in canonical categories.
-- 0 remaining legacy, NULL, or blank discount types.
-- Standardized frequencies reconcile to all 874,891
-- order-item staging rows.


-- @block Discount Type Integrity Validation
WITH discount_type_formatting AS (
    SELECT
        order_item_id,
        discount_type AS original_discount_type,
        LOWER(TRIM(discount_type)) AS formatted_discount_type
    FROM staging.order_items
),

discount_type_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('none', 'None'),
            ('seasonal sale', 'Seasonal Sale'),
            ('category promotion', 'Category Promotion'),
            ('coupon', 'Coupon'),
            ('clearance', 'Clearance'),
            ('product-specific', 'Product-Specific')
    ) AS mapping(type_key, canonical_type_key)
),

discount_type_standardization AS (
    SELECT
        f.order_item_id,
        f.original_discount_type,
        f.formatted_discount_type,
        COALESCE(
            m.canonical_type_key,
            f.formatted_discount_type
        ) AS standardized_discount_type
    FROM discount_type_formatting AS f
    LEFT JOIN discount_type_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_discount_type, '^legacy:', ''
            ) = m.type_key
)

SELECT
    (
        SELECT COUNT(*)
        FROM discount_type_formatting
    ) AS total_order_item_rows,
    COUNT(*) AS standardized_order_item_rows,
    (
        SELECT COUNT(*) - COUNT(DISTINCT type_key)
        FROM discount_type_mapping
    ) AS duplicate_mapping_key_rows,
    COUNT(*) FILTER(
        WHERE standardized_discount_type LIKE 'legacy:%'
    ) AS remaining_legacy_rows,
    COUNT(*) FILTER(
        WHERE standardized_discount_type IS NULL
    ) AS null_discount_type_rows,
    COUNT(*) FILTER(
        WHERE standardized_discount_type = ''
    ) AS blank_discount_type_rows
FROM discount_type_standardization;

-- Verified: 874,891 original and standardized order-item rows.
-- 0 duplicate mapping keys.
-- 0 remaining legacy, NULL, or blank discount types.
-- No rows lost or multiplied during standardization.
-- Row retention: 100%.

SELECT
    TRIM(discount_type) AS original_discount_type,
    COUNT(*) AS row_count
FROM staging.order_items
WHERE LOWER(TRIM(discount_type)) NOT LIKE 'legacy:%'
GROUP BY original_discount_type
ORDER BY row_count DESC;

-- Verified: 871,387 non-legacy discount type rows.
-- None = 584,922; NONE = 7,098.
-- Seasonal Sale = 94,828; SEASONAL SALE = 1,128.
-- Category Promotion = 81,569; CATEGORY PROMOTION = 951.
-- Coupon = 75,919; COUPON = 964.
-- Clearance = 18,860; CLEARANCE = 243.
-- Product-Specific = 4,852; PRODUCT-SPECIFIC = 53.
-- 860,950 canonical + 10,437 uppercase = 871,387 rows,
-- exactly matching the Part 1 non-legacy control total.
-- Canonical capitalization accounts for 98.80% of rows.
-- Naming is supported by the observed non-legacy frequency
-- distribution; original generator definitions were not verified.


-- ============================================================
-- Phase 3 - Task 17: Standardize Categorical Values
-- Table: staging.returns
-- Column: return_reason
-- ============================================================

-- ============================================================
-- Part 1: Formatting Standardization and Category Profiling
-- ============================================================

-- @block Return Reason Formatting Standardization and Category Profiling
WITH return_reason_formatting AS (
    SELECT
        return_id,
        return_reason AS original_return_reason,
        LOWER(TRIM(return_reason)) AS formatted_return_reason
    FROM staging.returns
)

SELECT
    COUNT(*) AS row_count,
    formatted_return_reason
FROM return_reason_formatting
GROUP BY formatted_return_reason
ORDER BY row_count DESC;

-- Verified: 77,716 total return staging rows.
-- Fourteen distinct formatted return reason categories:
-- 7 current and 7 legacy categories.
-- 77,423 current + 293 legacy = 77,716 rows.
-- Legacy values account for 0.38% of total rows.
-- 0 NULL or blank return reasons.
-- All seven legacy categories have corresponding
-- current categories.

-- ============================================================
-- Part 2 — Standardization and sample inspection
-- ============================================================

-- @block Return Reason Standardization and Sample Inspection
WITH return_reason_formatting AS (
    SELECT
        return_id,
        return_reason AS original_return_reason,
        LOWER(TRIM(return_reason)) AS formatted_return_reason
    FROM staging.returns
),

return_reason_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('changed mind', 'Changed Mind'),
            ('damaged', 'Damaged'),
            ('defective', 'Defective'),
            ('not as expected', 'Not as Expected'),
            ('wrong item', 'Wrong Item'),
            ('fit/size', 'Fit/Size'),
            ('other', 'Other')
    ) AS mapping(reason_key, canonical_reason_name)
),

return_reason_standardization AS (
    SELECT
        f.return_id,
        f.original_return_reason,
        f.formatted_return_reason,
        COALESCE(
            m.canonical_reason_name,
            f.formatted_return_reason
        ) AS standardized_return_reason
    FROM return_reason_formatting AS f
    LEFT JOIN return_reason_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_return_reason, '^legacy:', ''
        ) = m.reason_key
)

SELECT
    return_id,
    original_return_reason,
    formatted_return_reason,
    standardized_return_reason
FROM return_reason_standardization
WHERE formatted_return_reason LIKE 'legacy:%'
ORDER BY return_id
LIMIT 20;

-- Verified: 20/20 sampled legacy rows correctly standardized.
-- legacy:changed mind -> Changed Mind = 7 rows.
-- legacy:damaged -> Damaged = 9 rows.
-- legacy:defective -> Defective = 1 row.
-- legacy:wrong item -> Wrong Item = 2 rows.
-- legacy:not as expected -> Not as Expected = 1 row.
-- Sample covers 5 of 7 identified legacy categories.
-- Fit/Size and Other were not represented in the sample.

-- ============================================================
-- Part 3: Full-Table Validation and Reconciliation
-- ============================================================


-- @block Return Reason Validation and Reconciliation
WITH return_reason_formatting AS (
    SELECT
        return_id,
        return_reason AS original_return_reason,
        LOWER(TRIM(return_reason)) AS formatted_return_reason
    FROM staging.returns
),

return_reason_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('changed mind', 'Changed Mind'),
            ('damaged', 'Damaged'),
            ('defective', 'Defective'),
            ('not as expected', 'Not as Expected'),
            ('wrong item', 'Wrong Item'),
            ('fit/size', 'Fit/Size'),
            ('other', 'Other')
    ) AS mapping(reason_key, canonical_reason_name)
),

return_reason_standardization AS (
    SELECT
        f.return_id,
        f.original_return_reason,
        f.formatted_return_reason,
        COALESCE(
            m.canonical_reason_name,
            f.formatted_return_reason
        ) AS standardized_return_reason
    FROM return_reason_formatting AS f
    LEFT JOIN return_reason_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_return_reason, '^legacy:', ''
        ) = m.reason_key
)

SELECT
    COUNT(*) AS row_count,
    standardized_return_reason
FROM return_reason_standardization
GROUP BY standardized_return_reason
ORDER BY row_count DESC;

-- Verified: Changed Mind = 21,915 + 81 = 21,996 rows.
-- Damaged = 18,465 + 80 = 18,545 rows.
-- Defective = 13,031 + 45 = 13,076 rows.
-- Not as Expected = 10,034 + 39 = 10,073 rows.
-- Wrong Item = 5,808 + 18 = 5,826 rows.
-- Fit/Size = 5,225 + 20 = 5,245 rows.
-- Other = 2,945 + 10 = 2,955 rows.
-- Distinct formatted categories reduced from 14 to 7.
-- All 293 legacy rows accounted for in canonical categories.
-- 0 remaining legacy, NULL, or blank return reasons.
-- Standardized frequencies reconcile to all 77,716
-- return staging rows.

-- @block Return Reason Supplementary Integrity Validation
WITH return_reason_formatting AS (
    SELECT
        return_id,
        return_reason AS original_return_reason,
        LOWER(TRIM(return_reason)) AS formatted_return_reason
    FROM staging.returns
),

return_reason_mapping AS (
    SELECT *
    FROM (
        VALUES
            ('changed mind', 'Changed Mind'),
            ('damaged', 'Damaged'),
            ('defective', 'Defective'),
            ('not as expected', 'Not as Expected'),
            ('wrong item', 'Wrong Item'),
            ('fit/size', 'Fit/Size'),
            ('other', 'Other')
    ) AS mapping(reason_key, canonical_reason_name)
),

return_reason_standardization AS (
    SELECT
        f.return_id,
        f.original_return_reason,
        f.formatted_return_reason,
        COALESCE(
            m.canonical_reason_name,
            f.formatted_return_reason
        ) AS standardized_return_reason
    FROM return_reason_formatting AS f
    LEFT JOIN return_reason_mapping AS m
        ON REGEXP_REPLACE(
            f.formatted_return_reason, '^legacy:', ''
        ) = m.reason_key
)

SELECT
    (
        SELECT COUNT(*)
        FROM return_reason_formatting
    ) AS total_return_rows,
    COUNT(*) AS standardized_return_rows,
    (
        SELECT COUNT(*) - COUNT(DISTINCT reason_key)
        FROM return_reason_mapping
    ) AS duplicate_mapping_key_rows,
    COUNT(*) FILTER(
        WHERE standardized_return_reason LIKE 'legacy:%'
    ) AS remaining_legacy_rows,
    COUNT(*) FILTER(
        WHERE standardized_return_reason IS NULL
    ) AS null_return_reason_rows,
    COUNT(*) FILTER(
        WHERE standardized_return_reason = ''
    ) AS blank_return_reason_rows
FROM return_reason_standardization;

-- Verified: 77,716 original and standardized return rows.
-- 0 duplicate mapping keys.
-- 0 remaining legacy, NULL, or blank return reasons.
-- No rows lost or multiplied during standardization.
-- Row retention: 100%.

-- @block Return Reason Business Mapping Confirmation

SELECT
    TRIM(return_reason) AS original_return_reason,
    COUNT(*) AS row_count
FROM staging.returns
WHERE LOWER(TRIM(return_reason)) NOT LIKE 'legacy:%'
GROUP BY original_return_reason
ORDER BY row_count DESC;


-- Verified: 77,423 non-legacy return reason rows.
-- Changed Mind = 21,712; CHANGED MIND = 203.
-- Damaged = 18,290; DAMAGED = 175.
-- Defective = 12,894; DEFECTIVE = 137.
-- Not as Expected = 9,938; NOT AS EXPECTED = 96.
-- Wrong Item = 5,755; WRONG ITEM = 53.
-- Fit/Size = 5,168; FIT/SIZE = 57.
-- Other = 2,916; OTHER = 29.
-- 76,673 canonical + 750 uppercase = 77,423 rows,
-- exactly matching the Part 1 non-legacy control total.
-- Canonical capitalization accounts for 99.03% of rows.
-- Naming is supported by the observed non-legacy frequency
-- distribution; original generator definitions were not verified.