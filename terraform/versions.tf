terraform {
  required_version = ">= 1.6"

  cloud {
    organization = "dbt-snowflake-terraform"
    workspaces {
      name = "olist-snowflake"
    }
  }

  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = "~> 2.25"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}