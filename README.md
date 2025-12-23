# MIM Finance Credit Risk Analytics - Project Structure

```
mim-credit-risk-analytics/
│
├── README.md                         # Portfolio-ready documentation
├── requirements.txt                  # Python dependencies
├── .gitignore                        # Git ignore rules
├── docker-compose.yml                # PostgreSQL + pgAdmin setup
├── Makefile                          # Common commands
│
├── data/
│   ├── raw/                          # Raw generated data
│   ├── processed/                    # Cleaned data
│   └── synthetic_generator.py        # Data generation script
│
├── sql/
│   ├── schema/
│   │   ├── 01_create_database.sql
│   │   ├── 02_create_tables.sql
│   │   └── 03_create_indexes.sql
│   └── queries/
│       ├── portfolio_health.sql
│       └── risk_analysis.sql
│
├── dbt_project/
│   ├── dbt_project.yml
│   ├── profiles.yml
│   ├── models/
│   │   ├── staging/
│   │   │   ├── stg_customers.sql
│   │   │   ├── stg_loans.sql
│   │   │   └── stg_payments.sql
│   │   ├── intermediate/
│   │   │   ├── int_loan_performance.sql
│   │   │   └── int_customer_behavior.sql
│   │   └── marts/
│   │       ├── fct_loans.sql
│   │       ├── dim_customers.sql
│   │       └── metrics/
│   │           ├── portfolio_metrics.sql
│   │           └── risk_segments.sql
│   ├── macros/
│   │   └── naira_calculations.sql
│   └── tests/
│       └── assert_positive_amounts.sql
│
├── notebooks/
│   ├── 01_exploratory_data_analysis.ipynb
│   ├── 02_feature_engineering.ipynb
│   ├── 03_model_training.ipynb
│   └── 04_model_evaluation.ipynb
│
├── src/
│   ├── __init__.py
│   ├── etl/
│   │   ├── __init__.py
│   │   ├── extract.py
│   │   ├── transform.py
│   │   └── load.py
│   ├── models/
│   │   ├── __init__.py
│   │   ├── train.py
│   │   ├── predict.py
│   │   └── evaluate.py
│   └── utils/
│       ├── __init__.py
│       ├── database.py
│       └── config.py
│
├── app/
│   ├── streamlit_app.py              # Main dashboard
│   ├── pages/
│   │   ├── 1_Portfolio_Health.py
│   │   ├── 2_Risk_Analysis.py
│   │   ├── 3_Predictive_Models.py
│   │   └── 4_Customer_Segments.py
│   └── utils/
│       └── charts.py
│
├── api/
│   ├── main.py                       # FastAPI application
│   ├── routes/
│   │   ├── predictions.py
│   │   └── metrics.py
│   └── models/
│       └── schemas.py
│
├── tests/
│   ├── test_etl.py
│   ├── test_models.py
│   └── test_api.py
│
├── docs/
│   ├── business_context.md
│   ├── technical_architecture.md
│   ├── data_dictionary.md
│   └── model_documentation.md
│
└── dashboards/
    ├── power_bi/
    │   └── mim_credit_risk.pbix
    └── exports/
        └── data_for_powerbi.csv
```

## Key Components

### 1. Data Generation (`data/synthetic_generator.py`)
- Creates realistic Nigerian loan dataset
- 50,000+ customers, 100,000+ loans, 500,000+ payment records
- Includes demographics, mobile money patterns, alternative data

### 2. Database (`sql/`)
- Star schema design
- Optimized indexes for analytical queries
- Data quality constraints

### 3. dbt Project (`dbt_project/`)
- Staging: Raw data cleaning
- Intermediate: Business logic
- Marts: Analytics-ready tables
- Tests: Data quality validation

### 4. ML Pipeline (`src/models/`)
- Feature engineering
- Model training (multiple algorithms)
- Prediction API
- Model evaluation & monitoring

### 5. Dashboards (`app/`)
- Streamlit: Interactive ML app
- Power BI: Executive dashboards
- Real-time risk monitoring

### 6. API (`api/`)
- FastAPI REST endpoints
- Credit scoring service
- Model predictions

## Tech Stack

**Data Engineering:**
- PostgreSQL (database)
- Python (ETL)
- Docker (containerization)

**Analytics Engineering:**
- dbt (transformations)
- SQL (queries)

**ML Engineering:**
- scikit-learn, XGBoost, LightGBM
- pandas, numpy
- SHAP (explainability)

**Visualization:**
- Streamlit (web app)
- Power BI (dashboards)
- Plotly (interactive charts)

**DevOps:**
- Git/GitHub (version control)
- Docker Compose (orchestration)
- pytest (testing)