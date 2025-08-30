-- =============================================================================
-- SecondChef WrenAI Database Integration Script
-- =============================================================================
-- This script sets up WrenAI integration with existing SecondChef PostgreSQL database

-- Connect to your existing SecondChef database and run this script

-- =============================================================================
-- 1. CREATE WRENAI SCHEMA (Optional - for separation)
-- =============================================================================
-- Create a separate schema for WrenAI metadata tables
-- This keeps WrenAI tables separate from your SecondChef application data

CREATE SCHEMA IF NOT EXISTS wrenai;
COMMENT ON SCHEMA wrenai IS 'WrenAI metadata and configuration tables';

-- =============================================================================
-- 2. CREATE WRENAI USER (Optional - for security)
-- =============================================================================
-- Create a dedicated user for WrenAI with limited permissions
-- Replace 'your_password' with a strong password

DO $$
BEGIN
    -- Create user if it doesn't exist
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_user WHERE usename = 'wrenai_user') THEN
        CREATE USER wrenai_user WITH PASSWORD 'your_secure_password_here';
    END IF;
END
$$;

-- Grant necessary permissions for WrenAI operations
GRANT CONNECT ON DATABASE postgres TO wrenai_user;
GRANT USAGE ON SCHEMA public TO wrenai_user;
GRANT USAGE ON SCHEMA wrenai TO wrenai_user;

-- Grant read access to existing SecondChef tables for analysis
GRANT SELECT ON ALL TABLES IN SCHEMA public TO wrenai_user;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO wrenai_user;

-- Grant full access to WrenAI schema for metadata management
GRANT ALL PRIVILEGES ON SCHEMA wrenai TO wrenai_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA wrenai TO wrenai_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA wrenai TO wrenai_user;

-- Grant permissions for future tables
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO wrenai_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA wrenai GRANT ALL PRIVILEGES ON TABLES TO wrenai_user;

-- =============================================================================
-- 3. WRENAI METADATA TABLES SETUP
-- =============================================================================
-- Set the search path to include WrenAI schema
SET search_path TO wrenai, public;

-- WrenAI will create its own tables, but we can pre-create the schema structure
-- These are based on the migration files from the WrenAI codebase

-- Projects table (WrenAI metadata)
CREATE TABLE IF NOT EXISTS wrenai.project (
    id SERIAL PRIMARY KEY,
    type VARCHAR(255) COMMENT 'Project datasource type (e.g., postgresql, bigquery)',
    display_name VARCHAR(255) COMMENT 'Project display name',
    credentials TEXT COMMENT 'Database connection credentials (encrypted)',
    
    -- PostgreSQL specific
    project_id VARCHAR(255) COMMENT 'Database project identifier',
    dataset_id VARCHAR(255) COMMENT 'Database/schema identifier',
    
    -- Configuration
    catalog VARCHAR(255) COMMENT 'Catalog name',
    schema VARCHAR(255) DEFAULT 'public' COMMENT 'Schema name',
    
    -- Timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Models table (Data model definitions)
CREATE TABLE IF NOT EXISTS wrenai.model (
    id SERIAL PRIMARY KEY,
    project_id INTEGER REFERENCES wrenai.project(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL COMMENT 'Model name',
    display_name VARCHAR(255) COMMENT 'Human-readable model name',
    table_reference VARCHAR(255) COMMENT 'Actual database table name',
    properties JSONB COMMENT 'Model properties and metadata',
    cached BOOLEAN DEFAULT false COMMENT 'Whether model is cached',
    refresh_time VARCHAR(255) COMMENT 'Cache refresh schedule',
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(project_id, name)
);

-- Model columns table
CREATE TABLE IF NOT EXISTS wrenai.model_column (
    id SERIAL PRIMARY KEY,
    model_id INTEGER REFERENCES wrenai.model(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL COMMENT 'Column name',
    display_name VARCHAR(255) COMMENT 'Human-readable column name',
    type VARCHAR(255) COMMENT 'Data type',
    is_pk BOOLEAN DEFAULT false COMMENT 'Is primary key',
    not_null BOOLEAN DEFAULT false COMMENT 'Not null constraint',
    properties JSONB COMMENT 'Column properties and metadata',
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(model_id, name)
);

-- Relationships table
CREATE TABLE IF NOT EXISTS wrenai.relation (
    id SERIAL PRIMARY KEY,
    project_id INTEGER REFERENCES wrenai.project(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL COMMENT 'Relationship name',
    from_model_id INTEGER REFERENCES wrenai.model(id) ON DELETE CASCADE,
    from_column_id INTEGER REFERENCES wrenai.model_column(id) ON DELETE CASCADE,
    to_model_id INTEGER REFERENCES wrenai.model(id) ON DELETE CASCADE,
    to_column_id INTEGER REFERENCES wrenai.model_column(id) ON DELETE CASCADE,
    type VARCHAR(50) DEFAULT 'many_to_one' COMMENT 'Relationship type',
    properties JSONB COMMENT 'Relationship properties',
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(project_id, name)
);

-- =============================================================================
-- 4. SECONDCHEF SAMPLE DATA ANALYSIS VIEWS
-- =============================================================================
-- Create some sample views to help WrenAI understand your SecondChef data structure
-- Adjust these based on your actual SecondChef schema

-- Example: Revenue analysis view
CREATE OR REPLACE VIEW wrenai.revenue_analysis AS
SELECT 
    DATE_TRUNC('day', created_at) as order_date,
    COUNT(*) as total_orders,
    SUM(total_amount) as daily_revenue,
    AVG(total_amount) as avg_order_value,
    COUNT(DISTINCT customer_id) as unique_customers
FROM public.orders 
WHERE status = 'completed'
GROUP BY DATE_TRUNC('day', created_at)
ORDER BY order_date DESC;

-- Example: Customer insights view  
CREATE OR REPLACE VIEW wrenai.customer_insights AS
SELECT 
    c.id as customer_id,
    c.email,
    c.created_at as customer_since,
    COUNT(o.id) as total_orders,
    SUM(o.total_amount) as lifetime_value,
    MAX(o.created_at) as last_order_date,
    AVG(o.total_amount) as avg_order_value
FROM public.customers c
LEFT JOIN public.orders o ON c.id = o.customer_id
GROUP BY c.id, c.email, c.created_at;

-- Example: Popular items view
CREATE OR REPLACE VIEW wrenai.popular_items AS
SELECT 
    mi.name as item_name,
    mi.category,
    COUNT(oi.id) as times_ordered,
    SUM(oi.quantity) as total_quantity,
    SUM(oi.price * oi.quantity) as total_revenue,
    AVG(oi.price) as avg_price
FROM public.order_items oi
JOIN public.menu_items mi ON oi.menu_item_id = mi.id
JOIN public.orders o ON oi.order_id = o.id
WHERE o.status = 'completed'
GROUP BY mi.id, mi.name, mi.category
ORDER BY times_ordered DESC;

-- =============================================================================
-- 5. INDEXES FOR WRENAI PERFORMANCE
-- =============================================================================
-- Create indexes to improve WrenAI query performance

-- Indexes on WrenAI metadata tables
CREATE INDEX IF NOT EXISTS idx_wrenai_model_project_id ON wrenai.model(project_id);
CREATE INDEX IF NOT EXISTS idx_wrenai_model_column_model_id ON wrenai.model_column(model_id);
CREATE INDEX IF NOT EXISTS idx_wrenai_relation_project_id ON wrenai.relation(project_id);
CREATE INDEX IF NOT EXISTS idx_wrenai_relation_models ON wrenai.relation(from_model_id, to_model_id);

-- Indexes on common query patterns for your SecondChef data
-- Adjust these based on your actual table structure
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON public.orders(created_at);
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON public.orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON public.orders(status);
CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON public.order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_menu_item_id ON public.order_items(menu_item_id);

-- =============================================================================
-- 6. GRANT PERMISSIONS FOR WRENAI VIEWS
-- =============================================================================
-- Grant access to the analysis views
GRANT SELECT ON wrenai.revenue_analysis TO wrenai_user;
GRANT SELECT ON wrenai.customer_insights TO wrenai_user;
GRANT SELECT ON wrenai.popular_items TO wrenai_user;

-- =============================================================================
-- 7. SAMPLE BUSINESS INTELLIGENCE QUESTIONS
-- =============================================================================
-- Document common questions that WrenAI should be able to answer
-- These can be used to train and test the system

/*
Sample Questions WrenAI Should Handle for SecondChef:

REVENUE ANALYSIS:
- "What was our total revenue last month?"
- "Show me daily revenue trends for the past week"
- "What's our average order value this month?"
- "Which days have the highest revenue?"

CUSTOMER ANALYSIS:
- "How many new customers did we acquire this week?"
- "Who are our top 10 customers by lifetime value?"
- "What's our customer retention rate?"
- "Show me customers who haven't ordered in 30 days"

PRODUCT ANALYSIS:
- "What are our most popular menu items?"
- "Which items generate the most revenue?"
- "What's the average order size?"
- "Show me items that are frequently ordered together"

OPERATIONAL ANALYSIS:
- "How many orders do we process per day?"
- "What's our average delivery time?"
- "Which locations have the most orders?"
- "Show me order distribution by hour of day"

INVENTORY ANALYSIS:
- "Which ingredients are used most frequently?"
- "What's our inventory turnover rate?"
- "Show me items that are often out of stock"
*/

-- =============================================================================
-- 8. CONFIGURATION SUMMARY
-- =============================================================================
-- Document the configuration for easy reference

CREATE TABLE IF NOT EXISTS wrenai.integration_config (
    id SERIAL PRIMARY KEY,
    config_key VARCHAR(255) UNIQUE NOT NULL,
    config_value TEXT,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert configuration values
INSERT INTO wrenai.integration_config (config_key, config_value, description) VALUES
('database_type', 'postgresql', 'Database type for WrenAI integration'),
('schema_name', 'public', 'Primary schema for SecondChef data'),
('wrenai_schema', 'wrenai', 'Schema for WrenAI metadata'),
('business_domain', 'food_delivery', 'Business domain for context'),
('primary_tables', '["orders", "customers", "menu_items", "order_items"]', 'Primary business tables'),
('integration_date', CURRENT_DATE::text, 'Date of WrenAI integration setup')
ON CONFLICT (config_key) DO NOTHING;

-- =============================================================================
-- COMPLETION MESSAGE
-- =============================================================================
SELECT 
    'WrenAI database integration setup complete!' as status,
    'Schema: wrenai created' as schema_status,
    'User: wrenai_user configured' as user_status,
    'Sample views created for business intelligence' as views_status,
    'Ready for WrenAI deployment' as deployment_status;