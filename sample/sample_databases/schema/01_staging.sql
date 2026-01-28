-- =====================================================
-- Staging Tables (1차 테이블)
-- ADF ETL/ELT 테스트용 PostgreSQL 샘플 데이터베이스
-- =====================================================
-- 특징: FK 제약조건 제거, ETL 성능 최적화
-- =====================================================

-- 기존 테이블 삭제 (재실행 시)
DROP TABLE IF EXISTS stg_order_items;
DROP TABLE IF EXISTS stg_orders;
DROP TABLE IF EXISTS stg_products;
DROP TABLE IF EXISTS stg_customers;

-- =====================================================
-- 1. STG_CUSTOMERS (고객 정보)
-- =====================================================
CREATE TABLE stg_customers (
    customer_id INTEGER,
    customer_name VARCHAR(100),
    email VARCHAR(150),
    phone VARCHAR(20),
    country VARCHAR(50),
    city VARCHAR(50),
    registration_date DATE,
    customer_segment VARCHAR(20),  -- VIP, Regular, New
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    source_file VARCHAR(100),
    load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE stg_customers IS 'Staging: 고객 원천 데이터';
COMMENT ON COLUMN stg_customers.source_file IS 'CSV 파일명 추적';
COMMENT ON COLUMN stg_customers.load_date IS 'ETL 적재 일시';

-- =====================================================
-- 2. STG_PRODUCTS (제품 정보)
-- =====================================================
CREATE TABLE stg_products (
    product_id INTEGER,
    product_name VARCHAR(200),
    category VARCHAR(50),
    sub_category VARCHAR(50),
    brand VARCHAR(50),
    unit_price DECIMAL(10,2),
    stock_quantity INTEGER,
    supplier_country VARCHAR(50),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    source_file VARCHAR(100),
    load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE stg_products IS 'Staging: 제품 원천 데이터';
COMMENT ON COLUMN stg_products.category IS '제품 대분류';
COMMENT ON COLUMN stg_products.sub_category IS '제품 소분류';

-- =====================================================
-- 3. STG_ORDERS (주문 정보)
-- =====================================================
CREATE TABLE stg_orders (
    order_id INTEGER,
    customer_id INTEGER,
    order_date DATE,
    order_status VARCHAR(20),  -- Pending, Shipped, Delivered, Cancelled
    payment_method VARCHAR(30),
    shipping_country VARCHAR(50),
    shipping_city VARCHAR(50),
    total_amount DECIMAL(12,2),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    source_file VARCHAR(100),
    load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE stg_orders IS 'Staging: 주문 헤더 데이터';
COMMENT ON COLUMN stg_orders.order_status IS '주문 상태 (Pending/Shipped/Delivered/Cancelled)';

-- =====================================================
-- 4. STG_ORDER_ITEMS (주문 상세 항목)
-- =====================================================
CREATE TABLE stg_order_items (
    order_item_id INTEGER,
    order_id INTEGER,
    product_id INTEGER,
    quantity INTEGER,
    unit_price DECIMAL(10,2),
    discount_percent DECIMAL(5,2),
    line_total DECIMAL(12,2),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    source_file VARCHAR(100),
    load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE stg_order_items IS 'Staging: 주문 상세 라인 데이터';
COMMENT ON COLUMN stg_order_items.line_total IS '라인별 총액 (quantity * unit_price * (1 - discount_percent/100))';

-- =====================================================
-- 인덱스 생성 (ETL 성능 향상)
-- =====================================================
CREATE INDEX idx_stg_customers_id ON stg_customers(customer_id);
CREATE INDEX idx_stg_customers_load ON stg_customers(load_date);

CREATE INDEX idx_stg_products_id ON stg_products(product_id);
CREATE INDEX idx_stg_products_load ON stg_products(load_date);

CREATE INDEX idx_stg_orders_id ON stg_orders(order_id);
CREATE INDEX idx_stg_orders_customer ON stg_orders(customer_id);
CREATE INDEX idx_stg_orders_date ON stg_orders(order_date);
CREATE INDEX idx_stg_orders_load ON stg_orders(load_date);

CREATE INDEX idx_stg_order_items_order ON stg_order_items(order_id);
CREATE INDEX idx_stg_order_items_product ON stg_order_items(product_id);
CREATE INDEX idx_stg_order_items_load ON stg_order_items(load_date);

-- =====================================================
-- 완료 메시지
-- =====================================================
DO $$
BEGIN
    RAISE NOTICE '✓ Staging 테이블 생성 완료';
    RAISE NOTICE '  - stg_customers';
    RAISE NOTICE '  - stg_products';
    RAISE NOTICE '  - stg_orders';
    RAISE NOTICE '  - stg_order_items';
END $$;
