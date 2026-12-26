-- Workflow 07a: B2B CRM Revenue-Ops Lead Sync Audit Table
CREATE TABLE IF NOT EXISTS n8n_crm_leads (
    id SERIAL PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    company_name VARCHAR(255),
    website VARCHAR(500),
    deal_value NUMERIC(12, 2) DEFAULT 0,
    lead_source VARCHAR(100),
    icp_score INT CHECK (icp_score BETWEEN 1 AND 10),
    tier VARCHAR(20) NOT NULL, -- Hot | Warm | Cold
    industry VARCHAR(150),
    ai_summary TEXT,
    hubspot_contact_id VARCHAR(100),
    hubspot_deal_id VARCHAR(100),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_n8n_crm_leads_tier ON n8n_crm_leads (tier);
CREATE INDEX IF NOT EXISTS idx_n8n_crm_leads_updated ON n8n_crm_leads (updated_at DESC);

-- Workflow 07b: Global Error Monitor & Dead-Letter Queue (DLQ)
CREATE TABLE IF NOT EXISTS n8n_dead_letter_queue (
    id SERIAL PRIMARY KEY,
    execution_id VARCHAR(100),
    workflow_id VARCHAR(100),
    workflow_name VARCHAR(255) NOT NULL,
    failed_node VARCHAR(255),
    error_message TEXT NOT NULL,
    execution_url VARCHAR(500),
    status VARCHAR(30) DEFAULT 'open', -- open | retried | resolved
    occurred_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_n8n_dlq_status ON n8n_dead_letter_queue (status, occurred_at DESC);
