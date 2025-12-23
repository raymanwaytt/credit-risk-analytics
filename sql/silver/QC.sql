-- =====================================
-- Quality check silver layer
-- =====================================

-- Checking for customer_id that aren't unique
SELECT 
	customer_id, 
	COUNT(*)
FROM bronze.customers
GROUP BY customer_id
HAVING COUNT(*) > 1 OR customer_id IS NULL

-- checking for null date OR out of range date
SELECT created_at
FROM bronze.customers
WHERE created_at > now() OR created_at IS NULL

-- Checking for NULL OR NON-UNIQUE phone number 
SELECT phone_number
FROM bronze.customers
GROUP BY phone_number
HAVING COUNT(*) > 1 OR phone_number IS NULL

-- Checking for customers without email
SELECT 
	count(DISTINCT(customer_id)) AS customer_count,
	SUM (CASE 
			WHEN email = '' THEN 0 ELSE 1
		END) as unavailable_emails
FROM bronze.customers

-- Checking for BVN presence rate
SELECT 
	(count(DISTINCT(customer_id)) / SUM(CASE WHEN bvn = '' THEN 0 ELSE 1 END)) * 100 as available_bvn
FROM bronze.customers

-- KYC level should be in 0-3
SELECT kyc_level
FROM bronze.customers 
WHERE kyc_level NOT IN (0, 1, 2, 3)

-- 90% of customers should be 'active' status
SELECT DISTINCT(status), ROUND(100 * COUNT(*)::FLOAT/(SELECT COUNT(*) FROM bronze.customers)t)
FROM bronze.customers 
GROUP BY status



	
	








SELECT *
FROM silver.customer_profiles

bronze.loan_applications

bronze.credit_decisions

bronze.loans

bronze.repayment_schedule

bronze.payments

bronze.ledger_entries