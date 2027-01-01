output "public_ip" {
  value = azurerm_public_ip.app.ip_address
}

output "health_url" {
  value = "http://${azurerm_public_ip.app.ip_address}/health"
}

output "ssh_command" {
  value = "ssh azureuser@${azurerm_public_ip.app.ip_address}"
}

output "resource_group" {
  value = azurerm_resource_group.app.name
}

output "vm_name" {
  value = azurerm_linux_virtual_machine.app.name
}
