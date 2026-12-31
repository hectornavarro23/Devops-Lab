locals {
  tags = {
    Project   = "devops-lab"
    ManagedBy = "terraform"
  }
}

data "azurerm_client_config" "current" {}

# ---- Dónde se guardan los reportes ----
resource "azurerm_resource_group" "identity" {
  name     = "rg-devops-lab-identity"
  location = var.location
  tags     = local.tags
}

resource "random_string" "suffix" {
  length  = 8
  upper   = false
  special = false
}

resource "azurerm_storage_account" "reports" {
  name                            = "labreports${random_string.suffix.result}"
  resource_group_name             = azurerm_resource_group.identity.name
  location                        = azurerm_resource_group.identity.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false
  tags                            = local.tags
}

resource "azurerm_storage_container" "reports" {
  name                  = "reports"
  storage_account_id    = azurerm_storage_account.reports.id
  container_access_type = "private"
}

# ---- Quién es Jenkins ----
resource "azuread_application" "jenkins" {
  display_name = "jenkins-deployer"
}

resource "azuread_service_principal" "jenkins" {
  client_id = azuread_application.jenkins.client_id
}

resource "azuread_application_password" "jenkins" {
  application_id = azuread_application.jenkins.id
  display_name   = "jenkins"
  end_date       = timeadd(plantimestamp(), "2160h") # 90 días

  lifecycle {
    ignore_changes = [end_date] # si no, cada plan pediría un secreto nuevo
  }
}

# ---- Qué puede hacer: solo este contenedor ----
resource "azurerm_role_assignment" "jenkins_reports" {
  scope                = azurerm_storage_container.reports.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azuread_service_principal.jenkins.object_id
  principal_type       = "ServicePrincipal"
}

# Para que TÚ puedas leer los reportes
resource "azurerm_role_assignment" "me_reports" {
  scope                = azurerm_storage_account.reports.id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = data.azurerm_client_config.current.object_id
}
