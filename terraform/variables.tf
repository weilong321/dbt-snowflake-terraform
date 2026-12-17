variable "organization_name" {
  type        = string
  description = "Snowflake organization name (first part of the account identifier)"
}

variable "account_name" {
  type        = string
  description = "Snowflake account name (second part of the account identifier)"
}

variable "private_key_path" {
  type        = string
  description = "Path to the TERRAFORM_SVC private key file"
}