locals {
  tags = {
    Project   = "devops-lab"
    ManagedBy = "terraform"
  }
}

resource "azurerm_resource_group" "site" {
  name     = "rg-devops-lab-site"
  location = var.location
  tags     = local.tags
}

resource "random_string" "suffix" {
  length  = 8
  upper   = false
  special = false
}

resource "azurerm_storage_account" "site" {
  name                            = "labsite${random_string.suffix.result}"
  resource_group_name             = azurerm_resource_group.site.name
  location                        = azurerm_resource_group.site.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

resource "azurerm_storage_account_static_website" "site" {
  storage_account_id = azurerm_storage_account.site.id
  index_document     = "index.html"
}

resource "azurerm_storage_blob" "index" {
  name                 = "index.html"
  storage_container_id = "${azurerm_storage_account.site.id}/blobServices/default/containers/$web"
  type                 = "Block"
  content_type         = "text/html"
  source_content       = templatefile("${path.module}/index.html.tftpl", { message = var.message })

  # $web debe existir antes que el archivo
  depends_on = [azurerm_storage_account_static_website.site]
}
