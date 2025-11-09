resource "azurerm_service_plan" "service_plan" {
  name                = var.plan_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku_name            = var.sku_name
  os_type             = var.os_type
  tags                = var.tags
}

resource "azurerm_storage_account" "storage" {
  name                            = var.storage_account_name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  allow_nested_items_to_be_public = false
  tags                            = var.tags


  dynamic "network_rules" {
    for_each = var.virtual_network_subnet_id != null ? [1] : []

    content {
      virtual_network_subnet_ids = [var.virtual_network_subnet_id]
      bypass                     = ["AzureServices"]
      default_action             = "Deny"
    }
  }
}

resource "azurerm_storage_container" "container" {
  name                  = "${var.name}-container"
  storage_account_id    = azurerm_storage_account.storage.id
  container_access_type = "private"
}

resource "azurerm_function_app_flex_consumption" "function_app" {
  name                        = var.name
  resource_group_name         = var.resource_group_name
  location                    = var.location
  service_plan_id             = azurerm_service_plan.service_plan.id
  storage_container_type      = "blobContainer"
  storage_container_endpoint  = "${azurerm_storage_account.storage.primary_blob_endpoint}${azurerm_storage_container.container.name}"
  storage_authentication_type = "SystemAssignedIdentity"
  storage_access_key          = azurerm_storage_account.storage.primary_access_key
  runtime_name                = var.runtime_name
  runtime_version             = var.runtime_version
  maximum_instance_count      = var.maximum_instance_count
  instance_memory_in_mb       = var.instance_memory_in_mb
  virtual_network_subnet_id   = var.virtual_network_subnet_id
  tags                        = var.tags

  identity {
    type = "SystemAssigned"
  }

  site_config {
    application_insights_connection_string = var.app_insights_connection_string
  }

  app_settings = merge(
    var.app_settings,
    {
      "AzureWebJobsStorage"              = ""
      "AzureWebJobsStorage__accountName" = var.storage_account_name
    }
  )
}

resource "azurerm_role_assignment" "storage_roleassignment" {
  scope                = azurerm_storage_account.storage.id
  role_definition_name = "Storage Blob Data Owner"
  principal_id         = azurerm_function_app_flex_consumption.function_app.identity.0.principal_id
}


