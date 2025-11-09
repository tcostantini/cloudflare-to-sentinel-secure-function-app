data "azurerm_storage_account" "cloudflare_storage" {
  name                = var.config.cloudflare_storage.name
  resource_group_name = var.config.cloudflare_storage.resource_group_name
}