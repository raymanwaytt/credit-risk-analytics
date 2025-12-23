-- =========================
-- CREATE SCHEMA
-- =========================
CREATE SCHEMA bronze;
CREATE SCHEMA silver;
CREATE SCHEMA gold;


-- =========================
-- CREATE BRONZE TABLES
-- =========================

-- Create bronze.customers
DROP TABLE IF EXISTS bronze.customers CASCADE;
CREATE TABLE bronze.customers (
    customer_id TEXT,
    created_at TIMESTAMP,
    phone_number TEXT,
    email TEXT,
    bvn TEXT,
    kyc_level SMALLINT,
    status TEXT,
    _ingested_at TIMESTAMP DEFAULT now()
);

-- Create bronze.customer_profiles
DROP TABLE IF EXISTS bronze.customer_profiles CASCADE;
CREATE TABLE bronze.customer_profiles (
    customer_id TEXT,
    first_name TEXT,
    last_name TEXT,
    gender TEXT,
    date_of_birth DATE,
    state TEXT,
    occupation TEXT,
    monthly_income NUMERIC,
    updated_at TIMESTAMP,
    _ingested_at TIMESTAMP DEFAULT now()
);

-- Create bronze.loan_applications
DROP TABLE IF EXISTS bronze.loan_applications CASCADE;
CREATE TABLE bronze.loan_applications (
    application_id TEXT,
    customer_id TEXT,
    applied_at TIMESTAMP,
    requested_amount NUMERIC,
    requested_tenure INTEGER,
    purpose TEXT,
    channel TEXT,
    status TEXT,
    _ingested_at TIMESTAMP DEFAULT now()
);

-- Create bronze.credit_decisions
DROP TABLE IF EXISTS bronze.credit_decisions CASCADE;
CREATE TABLE bronze.credit_decisions (
    decision_id TEXT,
    application_id TEXT,
    decision_at TIMESTAMP,
    decision TEXT,
    model_score INTEGER,
    risk_band TEXT,
    reason_codes TEXT,
    model_version TEXT,
    _ingested_at TIMESTAMP DEFAULT now()
);

-- Create bronze.loans
DROP TABLE IF EXISTS bronze.loans CASCADE;
CREATE TABLE bronze.loans (
    loan_id TEXT,
    application_id TEXT,
    customer_id TEXT,
    principal_amount NUMERIC,
    interest_rate NUMERIC,
    tenure_months INTEGER,
    disbursed_at TIMESTAMP,
    maturity_date DATE,
    status TEXT,
    _ingested_at TIMESTAMP DEFAULT now()
);

-- Create bronze.repayment_schedule
DROP TABLE IF EXISTS bronze.repayment_schedule CASCADE;
CREATE TABLE bronze.repayment_schedule (
    schedule_id TEXT,
    loan_id TEXT,
    installment_number INTEGER,
    due_date DATE,
    principal_due NUMERIC,
    interest_due NUMERIC,
    _ingested_at TIMESTAMP DEFAULT now()
);

-- Create bronze.payments
DROP TABLE IF EXISTS bronze.payments CASCADE;
CREATE TABLE bronze.payments (
    payment_id TEXT,
    loan_id TEXT,
    paid_at TIMESTAMP,
    amount NUMERIC,
    channel TEXT,
    status TEXT,
    reference TEXT,
    _ingested_at TIMESTAMP DEFAULT now()
);

-- Create bronze.ledger_entries
DROP TABLE IF EXISTS bronze.ledger_entries CASCADE;
CREATE TABLE bronze.ledger_entries (
    entry_id TEXT,
    loan_id TEXT,
    entry_type TEXT,
    account TEXT,
    amount NUMERIC,
    created_at TIMESTAMP,
    _ingested_at TIMESTAMP DEFAULT now()
);