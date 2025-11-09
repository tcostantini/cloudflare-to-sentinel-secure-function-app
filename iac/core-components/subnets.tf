data "azurerm_subnet" "app_subnet" {
  name                 = var.config.apps_subnet.name
  virtual_network_name = var.config.apps_subnet.virtual_network_name
  resource_group_name  = var.config.apps_subnet.resource_group_name
}

