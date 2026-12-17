# The role dbt runs as.
resource "snowflake_account_role" "dbt" {
  provider = snowflake.useradmin
  name     = "DBT_PROD_ROLE"
}

# Lets SYSADMIN see and manage what the dbt role creates.
resource "snowflake_grant_account_role" "dbt_to_sysadmin" {
  provider         = snowflake.useradmin
  role_name        = snowflake_account_role.dbt.name
  parent_role_name = "SYSADMIN"
}

# Key pair for the dbt user. The private half is exposed in outputs.tf.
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