# dbt-snowflake-terraform
 
Olist e-commerce data modelled with **dbt** on **Snowflake**, with the infrastructure managed by **Terraform** and deployed through **GitHub Actions**.
 
> A self-built learning project on a Snowflake trial account. It is not production experience.
 
## Architecture
 
```mermaid
flowchart LR
  CSV["Olist CSVs (local, not in repo)"] -->|load_raw.py| RAW
  subgraph SF["Snowflake: OLIST_PROD (created by Terraform)"]
    RAW["RAW tables"] -->|dbt| STG["STAGING views"] -->|dbt| MARTS["MARTS star schema"]
    CI["CI schema (PR checks)"]
  end
  GH["GitHub Actions"] -->|terraform plan / apply| SF
  GH -->|dbt build| SF
```
 
## What it does
 
- **Terraform** creates the Snowflake environment: the `OLIST_PROD` database, an X-Small warehouse (60s auto-suspend), the `RAW`, `STAGING`, `MARTS` and `CI` schemas, a `DBT_PROD_ROLE` role and a `DBT_PROD_SVC` key-pair service user. Grants are least privilege: dbt can read `RAW` and create objects only in `STAGING`, `MARTS` and `CI`. State is stored in HCP Terraform.
- **dbt** builds 8 staging views and a star schema (4 dimensions plus `fct_order_items`, one row per order item), checked by 41 data tests. Two reconciliation tests compare the fact table to staging to catch join fan-out.
- **GitHub Actions**
  - Pull request: `terraform fmt`, `validate` and `plan`, then a dbt build into the `CI` schema.
  - Merge to `main`: `terraform apply`, then a dbt build into `STAGING` and `MARTS`.

## Lineage

<img width="944" height="810" alt="image" src="https://github.com/user-attachments/assets/cad122f8-5e0c-4b58-8677-3793eb1f3ec1" />

## Repo layout
 
```
.github/workflows/   PR checks and deploy workflows
terraform/           Snowflake infrastructure
models/              staging/ and marts/
tests/               reconciliation tests
macros/              generate_schema_name (routes prod models to STAGING / MARTS)
olist_warehouse/     load_raw.py, which loads the CSVs into RAW
profiles.yml         ci and prod Snowflake targets (environment variables only)
```

