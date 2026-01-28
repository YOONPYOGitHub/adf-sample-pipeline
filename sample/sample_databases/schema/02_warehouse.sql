-- =====================================================
-- Data Warehouse Tables (2차 테이블)
-- ADF ETL/ELT 테스트용 PostgreSQL 샘플 데이터베이스
-- =====================================================
-- 특징: 차원 모델링, 집계 테이블 포함
-- =====================================================

-- 기존 테이블 삭제 (재실행 시)
DROP TABLE IF EXISTS dw_daily_sales_summary;
DROP TABLE IF EXISTS dw_fact_orders;
DROP TABLE IF EXISTS dw_dim_products;
DROP TABLE IF EXISTS dw_dim_customers;

-- =====================================================
-- 1. DW_DIM_CUSTOMERS (고객 차원 테이블)
-- =====================================================
CREATE TABLE dw_dim_customers (
    customer_key SERIAL PRIMARY KEY,
    customer_id INTEGER,
    customer_name VARCHAR(100),
    email VARCHAR(150),
    phone VARCHAR(20),
    country VARCHAR(50),
    city VARCHAR(50),
    registration_date DATE,
    customer_segment VARCHAR(20),
    customer_lifetime_value DECIMAL(12,2) DEFAULT 0,
    total_orders INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE dw_dim_customers IS 'DW Dimension: 고객 차원 테이블';
COMMENT ON COLUMN dw_dim_customers.customer_key IS 'DW 내부 키 (Surrogate Key)';
COMMENT ON COLUMN dw_dim_customers.customer_id IS '원천 시스템 고객 ID';

-- =====================================================
-- 2. DW_DIM_PRODUCTS (제품 차원 테이블)
-- =====================================================
CREATE TABLE dw_dim_products (
    product_key SERIAL PRIMARY KEY,
    product_id INTEGER,
    product_name VARCHAR(200),
    category VARCHAR(50),
    sub_category VARCHAR(50),
    brand VARCHAR(50),
    unit_price DECIMAL(10,2),
    cost_price DECIMAL(10,2),
    supplier_country VARCHAR(50),
    is_available BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE dw_dim_products IS 'DW Dimension: 제품 차원 테이블';
COMMENT ON COLUMN dw_dim_products.product_key IS 'DW 내부 키 (Surrogate Key)';
COMMENT ON COLUMN dw_dim_products.product_id IS '원천 시스템 제품 ID';

-- =====================================================
-- 3. DW_FACT_ORDERS (주문 팩트 테이블)
-- =====================================================
CREATE TABLE dw_fact_orders (
    order_fact_key SERIAL PRIMARY KEY,
    order_id INTEGER,
    order_item_id INTEGER,
    customer_key INTEGER,
    product_key INTEGER,
    order_date DATE,
    order_year INTEGER,
    order_quarter INTEGER,
    order_month INTEGER,
    order_status VARCHAR(20),
    payment_method VARCHAR(30),
    shipping_country VARCHAR(50),
    shipping_city VARCHAR(50),
    quantity INTEGER,
    unit_price DECIMAL(10,2),
    discount_percent DECIMAL(5,2),
    discount_amount DECIMAL(10,2),
    line_total DECIMAL(12,2),
    revenue DECIMAL(12,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE dw_fact_orders IS 'DW Fact: 주문 팩트 테이블';
COMMENT ON COLUMN dw_fact_orders.revenue IS '실제 매출액 (line_total - discount_amount)';
COMMENT ON COLUMN dw_fact_orders.order_quarter IS '주문 분기 (1-4)';

-- =====================================================
-- 4. DW_DAILY_SALES_SUMMARY (일별 매출 집계 테이블)
-- =====================================================
CREATE TABLE dw_daily_sales_summary (
    summary_key SERIAL PRIMARY KEY,
    sales_date DATE,
    country VARCHAR(50),
    category VARCHAR(50),
    total_orders INTEGER,
    total_quantity INTEGER,
    total_revenue DECIMAL(15,2),
    total_discount DECIMAL(15,2),
    net_revenue DECIMAL(15,2),
    avg_order_value DECIMAL(12,2),
    unique_customers INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE dw_daily_sales_summary IS 'DW Aggregate: 일별 국가/카테고리별 매출 집계';
COMMENT ON COLUMN dw_daily_sales_summary.net_revenue IS '순 매출 (total_revenue - total_discount)';

-- =====================================================
-- 인덱스 생성 (조회 성능 향상)
-- =====================================================

-- Dimension Tables
CREATE UNIQUE INDEX idx_dw_dim_customers_id ON dw_dim_customers(customer_id);
CREATE INDEX idx_dw_dim_customers_segment ON dw_dim_customers(customer_segment);
CREATE INDEX idx_dw_dim_customers_country ON dw_dim_customers(country);

CREATE UNIQUE INDEX idx_dw_dim_products_id ON dw_dim_products(product_id);
CREATE INDEX idx_dw_dim_products_category ON dw_dim_products(category, sub_category);
CREATE INDEX idx_dw_dim_products_brand ON dw_dim_products(brand);

-- Fact Table
CREATE INDEX idx_dw_fact_orders_customer ON dw_fact_orders(customer_key);
CREATE INDEX idx_dw_fact_orders_product ON dw_fact_orders(product_key);
CREATE INDEX idx_dw_fact_orders_date ON dw_fact_orders(order_date);
CREATE INDEX idx_dw_fact_orders_year_month ON dw_fact_orders(order_year, order_month);
CREATE INDEX idx_dw_fact_orders_status ON dw_fact_orders(order_status);

-- Summary Table
CREATE UNIQUE INDEX idx_dw_daily_sales_date_country_cat ON dw_daily_sales_summary(sales_date, country, category);
CREATE INDEX idx_dw_daily_sales_date ON dw_daily_sales_summary(sales_date);
CREATE INDEX idx_dw_daily_sales_country ON dw_daily_sales_summary(country);

-- =====================================================
-- 완료 메시지
-- =====================================================
DO $$
BEGIN
    RAISE NOTICE '✓ Data Warehouse 테이블 생성 완료';
    RAISE NOTICE '  - dw_dim_customers (고객 차원)';
    RAISE NOTICE '  - dw_dim_products (제품 차원)';
    RAISE NOTICE '  - dw_fact_orders (주문 팩트)';
    RAISE NOTICE '  - dw_daily_sales_summary (일별 집계)';
END $$;
