-- Create silver.customers
DROP TABLE IF EXISTS silver.customers CASCADE;
CREATE TABLE silver.customers (
    customer_id UUID PRIMARY KEY,
    created_at TIMESTAMP NOT NULL,
    phone_number VARCHAR UNIQUE NOT NULL,
    email VARCHAR,
    bvn VARCHAR,
    kyc_level SMALLINT CHECK (kyc_level BETWEEN 0 AND 3),
    status VARCHAR CHECK (status IN ('active','blocked','suspended')),
	_last_updated TIMESTAMP DEFAULT now()
);

-- Create silver.customer_profiles
DROP TABLE IF EXISTS silver.customer_profiles CASCADE;
CREATE TABLE silver.customer_profiles (
    customer_id UUID PRIMARY KEY REFERENCES silver.customers(customer_id),
    first_name VARCHAR,
    last_name VARCHAR,
    gender VARCHAR,
    date_of_birth DATE,
    state VARCHAR,
    occupation VARCHAR,
    monthly_income NUMERIC,
    updated_at TIMESTAMP,
	_last_updated TIMESTAMP DEFAULT now()
);

-- Create silver.loan_applications
DROP TABLE IF EXISTS silver.loan_applications CASCADE;
CREATE TABLE silver.loan_applications (
    application_id UUID PRIMARY KEY,
    customer_id UUID REFERENCES silver.customers(customer_id),
    applied_at TIMESTAMP NOT NULL,
    requested_amount NUMERIC CHECK (requested_amount > 0),
    requested_tenure INTEGER CHECK (requested_tenure > 0),
    purpose VARCHAR,
    channel VARCHAR,
    status VARCHAR CHECK (status IN ('pending','approved','rejected')),
	_last_updated TIMESTAMP DEFAULT now()
);

-- Create silver.credit_decisions
DROP TABLE IF EXISTS silver.credit_decisions CASCADE;
CREATE TABLE silver.credit_decisions (
    decision_id UUID PRIMARY KEY,
    application_id UUID REFERENCES silver.loan_applications(application_id),
    decision_at TIMESTAMP,
    decision VARCHAR CHECK (decision IN ('approved','rejected')),
    model_score INTEGER,
    risk_band VARCHAR,
    reason_codes JSONB,
    model_version VARCHAR,
	_last_updated TIMESTAMP DEFAULT now()
);

-- Create silver.loans
DROP TABLE IF EXISTS silver.loans CASCADE;
CREATE TABLE silver.loans (
    loan_id UUID PRIMARY KEY,
    application_id UUID REFERENCES silver.loan_applications(application_id),
    customer_id UUID REFERENCES silver.customers(customer_id),
    principal_amount NUMERIC,
    interest_rate NUMERIC,
    tenure_months INTEGER,
    disbursed_at TIMESTAMP,
    maturity_date DATE,
    status VARCHAR CHECK (status IN ('active','closed','defaulted')),
	_last_updated TIMESTAMP DEFAULT now()
);

-- Create silver.repayment_schedule
DROP TABLE IF EXISTS silver.repayment_schedule CASCADE;
CREATE TABLE silver.repayment_schedule (
    schedule_id UUID PRIMARY KEY,
    loan_id UUID REFERENCES silver.loans(loan_id),
    installment_number INTEGER,
    due_date DATE,
    principal_due NUMERIC,
    interest_due NUMERIC,
	_last_updated TIMESTAMP DEFAULT now()
);

-- Create silver.payments
DROP TABLE IF EXISTS silver.payments CASCADE;
CREATE TABLE silver.payments (
    payment_id UUID PRIMARY KEY,
    loan_id UUID REFERENCES silver.loans(loan_id),
    paid_at TIMESTAMP,
    amount NUMERIC,
    channel VARCHAR,
    status VARCHAR,
    reference VARCHAR UNIQUE,
	_last_updated TIMESTAMP DEFAULT now()
);

-- Create silver.ledger_entries
DROP TABLE IF EXISTS silver.ledger_entries CASCADE;
CREATE TABLE silver.ledger_entries (
    entry_id UUID PRIMARY KEY,
    loan_id UUID REFERENCES silver.loans(loan_id),
    entry_type VARCHAR CHECK (entry_type IN ('debit','credit')),
    account VARCHAR,
    amount NUMERIC,
    created_at TIMESTAMP,
	_last_updated TIMESTAMP DEFAULT now()
);