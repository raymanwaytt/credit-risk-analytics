import uuid
import random
import numpy as np
import pandas as pd
from datetime import datetime, timedelta
from faker import Faker

# -----------------------------
# CONFIG
# -----------------------------
SEED = 42
N_CUSTOMERS = 20000
MAX_LOANS_PER_CUSTOMER = 4
START_DATE = datetime(2022, 1, 1)
END_DATE = datetime(2024, 12, 31)

np.random.seed(SEED)
random.seed(SEED)
fake = Faker()

STATES = ['Lagos','Abuja','Oyo','Rivers','Ogun','Delta','Anambra','Kano']
CHANNELS = ['app','ussd','agent']
PAYMENT_CHANNELS = ['wallet','transfer','ussd','card']
LOAN_PURPOSES = ['business','rent','school_fees','medical','emergency']

# -----------------------------
# HELPERS
# -----------------------------
def gen_uuid():
    return str(uuid.uuid4())

def rand_date(start, end):
    return start + timedelta(days=random.randint(0, (end-start).days))

# -----------------------------
# 1. CUSTOMERS (IDENTITY)
# -----------------------------
customers = []

for _ in range(N_CUSTOMERS):
    created_at = rand_date(START_DATE, END_DATE)
    customers.append({
        'customer_id': gen_uuid(),
        'created_at': created_at,
        'phone_number': fake.unique.msisdn(),
        'email': fake.email(),
        'bvn': fake.bothify(text='###########') if random.random() < 0.78 else None,
        'kyc_level': random.choices([0,1,2,3],[0.1,0.3,0.4,0.2])[0],
        'status': random.choices(['active','blocked','suspended'],[0.9,0.07,0.03])[0]
    })

customers_df = pd.DataFrame(customers)

# -----------------------------
# 2. CUSTOMER PROFILES (MUTABLE)
# -----------------------------
profiles = []

for _, c in customers_df.iterrows():
    profiles.append({
        'customer_id': c.customer_id,
        'first_name': fake.first_name(),
        'last_name': fake.last_name(),
        'gender': random.choice(['Male','Female']),
        'date_of_birth': fake.date_of_birth(minimum_age=21, maximum_age=60),
        'state': random.choice(STATES),
        'occupation': fake.job(),
        'monthly_income': round(np.random.lognormal(12, 0.6), 2),
        'updated_at': c.created_at + timedelta(days=random.randint(30, 600))
    })

profiles_df = pd.DataFrame(profiles)

# -----------------------------
# 3. LOAN APPLICATIONS
# -----------------------------
applications = []

for _, c in customers_df.iterrows():
    n_apps = random.randint(0, MAX_LOANS_PER_CUSTOMER)
    for _ in range(n_apps):
        applied_at = rand_date(c.created_at, END_DATE)
        applications.append({
            'application_id': gen_uuid(),
            'customer_id': c.customer_id,
            'applied_at': applied_at,
            'requested_amount': random.choice([20000,30000,50000,100000,200000]),
            'requested_tenure': random.choice([1,3,6,12]),
            'purpose': random.choice(LOAN_PURPOSES),
            'channel': random.choice(CHANNELS),
            'status': 'pending'
        })

applications_df = pd.DataFrame(applications)

# -----------------------------
# 4. CREDIT DECISIONS
# -----------------------------
decisions = []

for _, app in applications_df.iterrows():
    score = int(np.random.normal(650, 90))
    risk_band = (
        'low' if score >= 700 else
        'medium' if score >= 600 else
        'high'
    )

    approval_prob = {'low':0.9,'medium':0.7,'high':0.4}[risk_band]
    approved = random.random() < approval_prob

    decisions.append({
        'decision_id': gen_uuid(),
        'application_id': app.application_id,
        'decision_at': app.applied_at + timedelta(minutes=random.randint(5,60)),
        'decision': 'approved' if approved else 'rejected',
        'model_score': score,
        'risk_band': risk_band,
        'reason_codes': ['LOW_SCORE'] if not approved else [],
        'model_version': 'credit_v1.2'
    })

decisions_df = pd.DataFrame(decisions)

# update application status
applications_df = applications_df.merge(
    decisions_df[['application_id','decision']],
    on='application_id'
)
applications_df['status'] = applications_df['decision']
applications_df.drop(columns='decision', inplace=True)

# -----------------------------
# 5. LOANS (ONLY APPROVED)
# -----------------------------
loans = []

approved_apps = applications_df[applications_df.status=='approved']

for _, app in approved_apps.iterrows():
    disbursed_at = app.applied_at + timedelta(days=random.randint(1,3))
    tenure = app.requested_tenure
    rate = random.choice([0.05,0.08,0.12])

    loans.append({
        'loan_id': gen_uuid(),
        'application_id': app.application_id,
        'customer_id': app.customer_id,
        'principal_amount': app.requested_amount,
        'interest_rate': rate,
        'tenure_months': tenure,
        'disbursed_at': disbursed_at,
        'maturity_date': disbursed_at + timedelta(days=30*tenure),
        'status': 'active'
    })

loans_df = pd.DataFrame(loans)

# -----------------------------
# 6. REPAYMENT SCHEDULE
# -----------------------------
schedules = []

for _, loan in loans_df.iterrows():
    monthly_principal = loan.principal_amount / loan.tenure_months
    monthly_interest = (loan.principal_amount * loan.interest_rate) / loan.tenure_months

    for i in range(1, loan.tenure_months + 1):
        schedules.append({
            'schedule_id': gen_uuid(),
            'loan_id': loan.loan_id,
            'installment_number': i,
            'due_date': loan.disbursed_at + timedelta(days=30*i),
            'principal_due': round(monthly_principal,2),
            'interest_due': round(monthly_interest,2)
        })

schedule_df = pd.DataFrame(schedules)

# -----------------------------
# 7. PAYMENTS
# -----------------------------
payments = []

for _, sched in schedule_df.iterrows():
    if random.random() < 0.85:
        pay_date = sched.due_date + timedelta(days=random.randint(0,10))
        payments.append({
            'payment_id': gen_uuid(),
            'loan_id': sched.loan_id,
            'paid_at': pay_date,
            'amount': sched.principal_due + sched.interest_due,
            'channel': random.choice(PAYMENT_CHANNELS),
            'status': 'success',
            'reference': fake.uuid4()
        })

payments_df = pd.DataFrame(payments)

# -----------------------------
# 8. LEDGER (DOUBLE ENTRY)
# -----------------------------
ledger = []

for _, p in payments_df.iterrows():
    ledger.append({
        'entry_id': gen_uuid(),
        'loan_id': p.loan_id,
        'entry_type': 'credit',
        'account': 'principal',
        'amount': p.amount,
        'created_at': p.paid_at
    })

ledger_df = pd.DataFrame(ledger)

# -----------------------------
# SAVE
# -----------------------------
customers_df.to_csv('customers.csv', index=False)
profiles_df.to_csv('customer_profiles.csv', index=False)
applications_df.to_csv('loan_applications.csv', index=False)
decisions_df.to_csv('credit_decisions.csv', index=False)
loans_df.to_csv('loans.csv', index=False)
schedule_df.to_csv('repayment_schedule.csv', index=False)
payments_df.to_csv('payments.csv', index=False)
ledger_df.to_csv('ledger_entries.csv', index=False)

print("✅ Real-life fintech OLTP data generated.")