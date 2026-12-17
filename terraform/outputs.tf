output "dbt_private_key" {
  value     = tls_private_key.dbt.private_key_pem_pkcs8
  sensitive = true
}