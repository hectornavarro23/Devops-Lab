output "state_storage_account" {
  value = azurerm_storage_account.tf_state.name
}

output "state_storage_account_id" {
  value = azurerm_storage_account.tf_state.id
}
