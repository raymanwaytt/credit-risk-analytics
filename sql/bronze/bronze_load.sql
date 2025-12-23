/* =========================
BRONZE INGESTION SCRIPT
This script loads data from csv into the bronze schema

Run this on terminal
psql -U postgres -d credit_risk_analytics -f "C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics\sql/bronze\bronze_load.sql"
========================= */

\echo 'Loading bronze.customers';
TRUNCATE TABLE bronze.customers RESTART IDENTITY;
\copy bronze.customers (customer_id, created_at, phone_number, email, bvn, kyc_level, status) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/customers.csv' WITH (FORMAT CSV, HEADER);

\echo 'Loading bronze.customer_profiles';
TRUNCATE TABLE bronze.customer_profiles RESTART IDENTITY;
\copy bronze.customer_profiles (customer_id, first_name, last_name, gender, date_of_birth, state, occupation, monthly_income, updated_at) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/customer_profiles.csv' WITH (FORMAT CSV, HEADER);

\echo 'Loading bronze.loan_applications';
TRUNCATE TABLE bronze.loan_applications RESTART IDENTITY;
\copy bronze.loan_applications (application_id, customer_id, applied_at, requested_amount, requested_tenure, purpose, channel, status) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/loan_applications.csv' WITH (FORMAT CSV, HEADER);

\echo 'Loading bronze.credit_decisions';
TRUNCATE TABLE bronze.credit_decisions RESTART IDENTITY;
\copy bronze.credit_decisions (decision_id, application_id, decision_at, decision, model_score, risk_band, reason_codes, model_version) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/credit_decisions.csv' WITH (FORMAT CSV, HEADER);

\echo 'Loading bronze.loans';
TRUNCATE TABLE bronze.loans RESTART IDENTITY;
\copy bronze.loans (loan_id, application_id, customer_id, principal_amount, interest_rate, tenure_months, disbursed_at, maturity_date, status) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/loans.csv' WITH (FORMAT CSV, HEADER);

\echo 'Loading bronze.repayment_schedule';
TRUNCATE TABLE bronze.repayment_schedule RESTART IDENTITY;
\copy bronze.repayment_schedule (schedule_id, loan_id, installment_number, due_date, principal_due, interest_due) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/repayment_schedule.csv' WITH (FORMAT CSV, HEADER);

\echo 'Loading bronze.payments';
TRUNCATE TABLE bronze.payments RESTART IDENTITY;
\copy bronze.payments (payment_id, loan_id, paid_at, amount, channel, status, reference) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/payments.csv' WITH (FORMAT CSV, HEADER);

\echo 'Loading bronze.ledger_entries';
TRUNCATE TABLE bronze.ledger_entries RESTART IDENTITY;
\copy bronze.ledger_entries (entry_id, loan_id, entry_type, account, amount, created_at) FROM 'C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/ledger_entries.csv' WITH (FORMAT CSV, HEADER);

\echo '✅ Bronze ingestion complete'