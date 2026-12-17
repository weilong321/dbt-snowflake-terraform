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
 
## Reproduce
 
Prerequisites: a Snowflake trial account, Terraform, a free HCP Terraform account, `uv` and Python 3.12.
 
1. In Snowflake, create a `TERRAFORM_SVC` service user with an RSA public key and the `SYSADMIN` and `SECURITYADMIN` roles.
2. Create `terraform/terraform.tfvars` with `organization_name`, `account_name` and `private_key_path`. Set your HCP organization in `terraform/versions.tf`. Then run `terraform init` and `terraform apply` from `terraform/`.
3. Download the [Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) into `olist_warehouse/seeds/`. Set `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER` and `SNOWFLAKE_PASSWORD`, then run:
   ```
   uv run --with snowflake-connector-python python olist_warehouse/load_raw.py
   ```
4. Save the dbt key outside the repo with `terraform output -raw dbt_private_key`. Set `SNOWFLAKE_ACCOUNT` and `SNOWFLAKE_PRIVATE_KEY_PATH`, then run:
   ```
   uv run dbt build --target prod --exclude resource_type:seed
   ```
 
GitHub secrets used by the workflows: `SNOWFLAKE_ORG`, `SNOWFLAKE_ACCOUNT_NAME`, `TF_API_TOKEN`, `TF_SNOWFLAKE_PRIVATE_KEY`, `DBT_PRIVATE_KEY`.
 
## Trade-offs
 
- One environment on a trial account, with small data.
- `TERRAFORM_SVC` has broad roles for simplicity. Production would use least privilege.
- Terraform generates the dbt key pair, so the private key sits in state (encrypted by HCP Terraform). Production would keep keys in a secrets manager.
- The `CI` schema is shared, so concurrent PRs could overwrite each other. Production would use a schema per PR or a zero-copy clone.
- Not included: incremental models, snapshots, masking policies and resource monitors.
 
## Data
 
[Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), licensed CC BY-NC-SA 4.0. The data is not included in this repository.