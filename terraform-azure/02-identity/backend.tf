terraform {
  backend "azurerm" {
    storage_account_name = "tfstatev4nisger"
    container_name       = "tfstate"
    key                  = "02-identity.tfstate"
    use_azuread_auth     = true
  }
}
