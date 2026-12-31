locals {
  tags = {
    Project   = "devops-lab"
    ManagedBy = "terraform"
  }
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "bootstrap" {
  name     = "rg-devops-lab-bootstrap"
  location = var.location
  tags     = local.tags
}

resource "random_string" "suffix" {
 length  = 8
  upper   = false
  special = false

  lifecycle {
    ignore_changes = [upper, special]
  }

}

resource "azurerm_storage_account" "tf_state" {
  name                            = "tfstate${random_string.suffix.result}"
  resource_group_name             = azurerm_resource_group.bootstrap.name
  location                        = azurerm_resource_group.bootstrap.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false

  blob_properties {
    versioning_enabled = true # permite recuperar un estado anterior
  }

  tags = local.tags
}

resource "azurerm_storage_container" "tf_state" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.tf_state.id
  container_access_type = "private"
}

# Ser Owner no te deja leer los blobs: necesitas un rol de datos
resource "azurerm_role_assignment" "me_state" {
  scope                = azurerm_storage_account.tf_state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Borra versiones viejas a los 30 días
resource "azurerm_storage_management_policy" "tf_state" {
  storage_account_id = azurerm_storage_account.tf_state.id

  rule {
    name    = "expire-old-state-versions"
    enabled = true
    filters {
      blob_types = ["blockBlob"]
    }
    actions {
      version {
        delete_after_days_since_creation = 30
      }
    }
  }
}
