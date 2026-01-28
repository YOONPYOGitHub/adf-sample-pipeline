-- =====================================================
-- Data Warehouse 변환 스크립트
-- Staging → Data Warehouse Tables
-- =====================================================
-- ETL 변환 로직: Staging 테이블에서 DW 테이블로 데이터 변환
-- =====================================================

\echo '=== DW 변환 시작 ==='

-- =====================================================
-- 1. DW_DIM_CUSTOMERS (고객 차원 테이블)
-- =====================================================
\echo '1. 고객 차원 테이블 적재 중...'

INSERT INTO dw_dim_customers (
    customer_id,
    customer_name,
    email,
    phone,
    country,
    city,
    registration_date,
    customer_segment,
    customer_lifetime_value,
    total_orders,
    is_active,
    updated_at
)
SELECT 
    c.customer_id,
    c.customer_name,
    c.email,
    c.phone,
    c.country,
    c.city,
    c.registration_date,
    c.customer_segment,
    COALESCE(SUM(o.total_amount), 0) AS customer_lifetime_value,
    COUNT(DISTINCT o.order_id) AS total_orders,
    TRUE AS is_active,
    CURRENT_TIMESTAMP AS updated_at
FROM stg_customers c
LEFT JOIN stg_orders o ON c.customer_id = o.customer_id
    AND o.order_status != 'Cancelled'
GROUP BY 
    c.customer_id,
    c.customer_name,
    c.email,
    c.phone,
    c.country,
    c.city,
    c.registration_date,
    c.customer_segment
ON CONFLICT (customer_id) DO UPDATE SET
    customer_name = EXCLUDED.customer_name,
    email = EXCLUDED.email,
    phone = EXCLUDED.phone,
    country = EXCLUDED.country,
    city = EXCLUDED.city,
    customer_segment = EXCLUDED.customer_segment,
    customer_lifetime_value = EXCLUDED.customer_lifetime_value,
    total_orders = EXCLUDED.total_orders,
    updated_at = CURRENT_TIMESTAMP;

-- =====================================================
-- 2. DW_DIM_PRODUCTS (제품 차원 테이블)
-- =====================================================
\echo '2. 제품 차원 테이블 적재 중...'

INSERT INTO dw_dim_products (
    product_id,
    product_name,
    category,
    sub_category,
    brand,
    unit_price,
    cost_price,
    supplier_country,
    is_available,
    updated_at
)
SELECT 
    product_id,
    product_name,
    category,
    sub_category,
    brand,
    unit_price,
    ROUND(unit_price * 0.6, 2) AS cost_price,  -- 가정: 원가는 판매가의 60%
    supplier_country,
    CASE WHEN stock_quantity > 0 THEN TRUE ELSE FALSE END AS is_available,
    CURRENT_TIMESTAMP AS updated_at
FROM stg_products
ON CONFLICT (product_id) DO UPDATE SET
    product_name = EXCLUDED.product_name,
    category = EXCLUDED.category,
    sub_category = EXCLUDED.sub_category,
    brand = EXCLUDED.brand,
    unit_price = EXCLUDED.unit_price,
    cost_price = EXCLUDED.cost_price,
    supplier_country = EXCLUDED.supplier_country,
    is_available = EXCLUDED.is_available,
    updated_at = CURRENT_TIMESTAMP;

-- =====================================================
-- 3. DW_FACT_ORDERS (주문 팩트 테이블)
-- =====================================================
\echo '3. 주문 팩트 테이블 적재 중...'

INSERT INTO dw_fact_orders (
    order_id,
    order_item_id,
    customer_key,
    product_key,
    order_date,
    order_year,
    order_quarter,
    order_month,
    order_status,
    payment_method,
    shipping_country,
    shipping_city,
    quantity,
    unit_price,
    discount_percent,
    discount_amount,
    line_total,
    revenue,
    updated_at
)
SELECT 
    o.order_id,
    oi.order_item_id,
    dc.customer_key,
    dp.product_key,
    o.order_date,
    EXTRACT(YEAR FROM o.order_date) AS order_year,
    EXTRACT(QUARTER FROM o.order_date) AS order_quarter,
    EXTRACT(MONTH FROM o.order_date) AS order_month,
    o.order_status,
    o.payment_method,
    o.shipping_country,
    o.shipping_city,
    oi.quantity,
    oi.unit_price,
    oi.discount_percent,
    ROUND(oi.unit_price * oi.quantity * oi.discount_percent / 100, 2) AS discount_amount,
    oi.line_total,
    ROUND(oi.line_total - (oi.unit_price * oi.quantity * oi.discount_percent / 100), 2) AS revenue,
    CURRENT_TIMESTAMP AS updated_at
FROM stg_orders o
INNER JOIN stg_order_items oi ON o.order_id = oi.order_id
INNER JOIN dw_dim_customers dc ON o.customer_id = dc.customer_id
INNER JOIN dw_dim_products dp ON oi.product_id = dp.product_id
WHERE o.order_status != 'Cancelled'
ON CONFLICT (order_id, order_item_id) DO UPDATE SET
    order_status = EXCLUDED.order_status,
    quantity = EXCLUDED.quantity,
    unit_price = EXCLUDED.unit_price,
    discount_percent = EXCLUDED.discount_percent,
    discount_amount = EXCLUDED.discount_amount,
    line_total = EXCLUDED.line_total,
    revenue = EXCLUDED.revenue,
    updated_at = CURRENT_TIMESTAMP;

-- =====================================================
-- 4. DW_DAILY_SALES_SUMMARY (일별 매출 집계)
-- =====================================================
\echo '4. 일별 매출 집계 테이블 적재 중...'

INSERT INTO dw_daily_sales_summary (
    sales_date,
    country,
    category,
    total_orders,
    total_quantity,
    total_revenue,
    total_discount,
    net_revenue,
    avg_order_value,
    unique_customers,
    updated_at
)
SELECT 
    f.order_date AS sales_date,
    f.shipping_country AS country,
    p.category,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_quantity,
    SUM(f.line_total) AS total_revenue,
    SUM(f.discount_amount) AS total_discount,
    SUM(f.revenue) AS net_revenue,
    ROUND(SUM(f.revenue) / COUNT(DISTINCT f.order_id), 2) AS avg_order_value,
    COUNT(DISTINCT f.customer_key) AS unique_customers,
    CURRENT_TIMESTAMP AS updated_at
FROM dw_fact_orders f
INNER JOIN dw_dim_products p ON f.product_key = p.product_key
GROUP BY 
    f.order_date,
    f.shipping_country,
    p.category
ON CONFLICT (sales_date, country, category) DO UPDATE SET
    total_orders = EXCLUDED.total_orders,
    total_quantity = EXCLUDED.total_quantity,
    total_revenue = EXCLUDED.total_revenue,
    total_discount = EXCLUDED.total_discount,
    net_revenue = EXCLUDED.net_revenue,
    avg_order_value = EXCLUDED.avg_order_value,
    unique_customers = EXCLUDED.unique_customers,
    updated_at = CURRENT_TIMESTAMP;

\echo '=== DW 변환 완료 ==='

-- =====================================================
-- 변환된 데이터 건수 확인
-- =====================================================
\echo ''
\echo '=== DW 데이터 건수 ==='

SELECT 'dw_dim_customers' AS table_name, COUNT(*) AS row_count FROM dw_dim_customers
UNION ALL
SELECT 'dw_dim_products', COUNT(*) FROM dw_dim_products
UNION ALL
SELECT 'dw_fact_orders', COUNT(*) FROM dw_fact_orders
UNION ALL
SELECT 'dw_daily_sales_summary', COUNT(*) FROM dw_daily_sales_summary;

-- =====================================================
-- 데이터 품질 검증
-- =====================================================
\echo ''
\echo '=== 데이터 품질 검증 ==='

-- 고객별 매출 상위 5명
\echo ''
\echo '고객별 매출 TOP 5:'
SELECT 
    customer_name,
    country,
    customer_segment,
    customer_lifetime_value,
    total_orders
FROM dw_dim_customers
ORDER BY customer_lifetime_value DESC
LIMIT 5;

-- 일별 매출 집계 샘플
\echo ''
\echo '일별 매출 집계 샘플 (최근 7일):'
SELECT 
    sales_date,
    country,
    category,
    total_orders,
    total_quantity,
    net_revenue
FROM dw_daily_sales_summary
ORDER BY sales_date DESC, net_revenue DESC
LIMIT 10;

-- 카테고리별 매출 집계
\echo ''
\echo '카테고리별 총 매출:'
SELECT 
    p.category,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_quantity,
    ROUND(SUM(f.revenue), 2) AS total_revenue
FROM dw_fact_orders f
INNER JOIN dw_dim_products p ON f.product_key = p.product_key
GROUP BY p.category
ORDER BY total_revenue DESC;
