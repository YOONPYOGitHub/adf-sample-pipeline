-- =====================================================
-- Staging 데이터 적재 스크립트
-- CSV → Staging Tables
-- =====================================================

-- 기존 데이터 삭제 (재실행 시)
TRUNCATE TABLE stg_order_items;
TRUNCATE TABLE stg_orders;
TRUNCATE TABLE stg_products;
TRUNCATE TABLE stg_customers;

-- =====================================================
-- COPY 명령으로 CSV 데이터 로드
-- =====================================================
-- 경로는 실제 환경에 맞게 수정하세요

\echo '=== CSV 데이터 로딩 시작 ==='

-- 1. 고객 데이터 로드
\echo '1. Loading customers...'
\copy stg_customers(customer_id, customer_name, email, phone, country, city, registration_date, customer_segment) FROM 'csv/customers.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- 2. 제품 데이터 로드
\echo '2. Loading products...'
\copy stg_products(product_id, product_name, category, sub_category, brand, unit_price, stock_quantity, supplier_country) FROM 'csv/products.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- 3. 주문 데이터 로드
\echo '3. Loading orders...'
\copy stg_orders(order_id, customer_id, order_date, order_status, payment_method, shipping_country, shipping_city, total_amount) FROM 'csv/orders.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- 4. 주문 상세 데이터 로드
\echo '4. Loading order items...'
\copy stg_order_items(order_item_id, order_id, product_id, quantity, unit_price, discount_percent, line_total) FROM 'csv/order_items.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

\echo '=== CSV 데이터 로딩 완료 ==='

-- =====================================================
-- 로드된 데이터 건수 확인
-- =====================================================
\echo ''
\echo '=== 로드된 데이터 건수 ==='

SELECT 'stg_customers' AS table_name, COUNT(*) AS row_count FROM stg_customers
UNION ALL
SELECT 'stg_products', COUNT(*) FROM stg_products
UNION ALL
SELECT 'stg_orders', COUNT(*) FROM stg_orders
UNION ALL
SELECT 'stg_order_items', COUNT(*) FROM stg_order_items;

-- =====================================================
-- 데이터 샘플 조회
-- =====================================================
\echo ''
\echo '=== 고객 데이터 샘플 (상위 5건) ==='
SELECT customer_id, customer_name, country, city, customer_segment
FROM stg_customers
ORDER BY customer_id
LIMIT 5;

\echo ''
\echo '=== 주문 데이터 샘플 (최근 5건) ==='
SELECT order_id, customer_id, order_date, order_status, total_amount
FROM stg_orders
ORDER BY order_date DESC
LIMIT 5;
