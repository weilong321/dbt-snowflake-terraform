# Snowflake objects, created with the SYSADMIN provider.

resource "snowflake_database" "prod" {
  name = "OLIST_PROD"
}

resource "snowflake_warehouse" "prod" {
  name                = "OLIST_PROD_WH"
  warehouse_size      = "XSMALL"
  auto_suspend        = 60
  auto_resume         = true
  initially_suspended = true
}

# Loaded source data.
resource "snowflake_schema" "raw" {
  name     = "RAW"
  database = snowflake_database.prod.name
}

# dbt staging views (cleaned copies of raw tables).
resource "snowflake_schema" "staging" {
  name     = "STAGING"
  database = snowflake_database.prod.name
}

# dbt marts (star schema tables).
resource "snowflake_schema" "marts" {
  name     = "MARTS"
  database = snowflake_database.prod.name
}

# Scratch space for pull request checks.
resource "snowflake_schema" "ci" {
  name     = "CI"
  database = snowflake_database.prod.name
}