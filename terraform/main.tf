terraform {
  cloud {
    organization = "dbt-snowflake-terraform"
    workspaces {
      name = "olist-snowflake"
    }
  }
  required_providers {
    snowflake = { source = "snowflakedb/snowflake" }
    tls       = { source = "hashicorp/tls" }
  }
}

variable "organization_name" { type = string }
variable "account_name"      { type = string }
variable "private_key_path"  { type = string }

provider "snowflake" {
  organization_name = var.organization_name
  account_name      = var.account_name
  user              = "TERRAFORM_SVC"
  role              = "SYSADMIN"
  authenticator     = "SNOWFLAKE_JWT"
  private_key       = file(var.private_key_path)
}

provider "snowflake" {
  alias             = "useradmin"
  organization_name = var.organization_name
  account_name      = var.account_name
  user              = "TERRAFORM_SVC"
  role              = "USERADMIN"
  authenticator     = "SNOWFLAKE_JWT"
  private_key       = file(var.private_key_path)
}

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

resource "snowflake_schema" "raw" {
  name     = "RAW"
  database = snowflake_database.prod.name
}

resource "snowflake_schema" "analytics" {
  name     = "ANALYTICS"
  database = snowflake_database.prod.name
}

resource "snowflake_schema" "ci" {
  name     = "CI"
  database = snowflake_database.prod.name
}

resource "snowflake_account_role" "dbt" {
  provider = snowflake.useradmin
  name     = "DBT_PROD_ROLE"
}

resource "snowflake_grant_account_role" "dbt_to_sysadmin" {
  provider         = snowflake.useradmin
  role_name        = snowflake_account_role.dbt.name
  parent_role_name = "SYSADMIN"
}

resource "tls_private_key" "dbt" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "snowflake_user" "dbt" {
  provider          = snowflake.useradmin
  name              = "DBT_PROD_SVC"
  default_warehouse = snowflake_warehouse.prod.name
  default_role      = snowflake_account_role.dbt.name
  rsa_public_key    = substr(tls_private_key.dbt.public_key_pem, 27, 398)
}

resource "snowflake_grant_account_role" "dbt_to_user" {
  provider  = snowflake.useradmin
  role_name = snowflake_account_role.dbt.name
  user_name = snowflake_user.dbt.name
}

resource "snowflake_grant_privileges_to_account_role" "wh_usage" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.dbt.name
  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.prod.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "db_usage" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.dbt.name
  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.prod.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "raw_usage" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.dbt.name
  on_schema {
    schema_name = snowflake_schema.raw.fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "raw_select_all" {
  provider          = snowflake.useradmin
  privileges        = ["SELECT"]
  account_role_name = snowflake_account_role.dbt.name
  on_schema_object {
    all {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.raw.fully_qualified_name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "raw_select_future" {
  provider          = snowflake.useradmin
  privileges        = ["SELECT"]
  account_role_name = snowflake_account_role.dbt.name
  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.raw.fully_qualified_name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "analytics_build" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE", "CREATE TABLE", "CREATE VIEW"]
  account_role_name = snowflake_account_role.dbt.name
  on_schema {
    schema_name = snowflake_schema.analytics.fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "ci_build" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE", "CREATE TABLE", "CREATE VIEW"]
  account_role_name = snowflake_account_role.dbt.name
  on_schema {
    schema_name = snowflake_schema.ci.fully_qualified_name
  }
}

output "dbt_private_key" {
  value     = tls_private_key.dbt.private_key_pem_pkcs8
  sensitive = true
}