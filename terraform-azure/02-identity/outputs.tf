output "tenant_id" {
  value = data.azurerm_client_config.current.tenant_id
}

output "reports_storage_account" {
  value = azurerm_storage_account.reports.name
}

output "jenkins_client_id" {
  value = azuread_application.jenkins.client_id
}

output "jenkins_client_secret" {
  value     = azuread_application_password.jenkins.value
  sensitive = true
}
