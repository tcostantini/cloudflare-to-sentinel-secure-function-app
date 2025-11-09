locals {
  flex_function_apps = [{
    name                           = "${local.grouping_resource}-001-func"
    plan_name                      = "${local.grouping_resource}-001-asp"
    storage_account_name           = "${local.grouping_resource_storage}st"
    sku_name                       = "FC1"
    os_type                        = "Linux"
    resource_group_name            = local.resource_group_name
    runtime_name                   = "python"
    runtime_version                = "3.12"
    maximum_instance_count         = 40
    instance_memory_in_mb          = 2048
    virtual_network_subnet_id      = data.azurerm_subnet.app_subnet.id
    app_insights_connection_string = azurerm_application_insights.app_insights.connection_string
    app_settings = {
      "MAX_CONCURRENT_PROCESSING_FILES" = "20"
      "MAX_BUCKET_SIZE"                 = "2000"
      "MAX_CHUNK_SIZE_MB"               = "1"
      "STORAGE_ACCOUNT_NAME"            = var.config.cloudflare_storage.name
      "CONTAINER_NAME"                  = "pdns"
      "DCR_ENDPOINT_URI"                = azapi_resource.dcr.output.properties.endpoints.logsIngestion
      "DCR_IMMUTABLE_ID"                = azapi_resource.dcr.output.properties.immutableId
      "DCR_STREAM_NAME"                 = local.data_collection_rule.stream_name
    }
  }]
}



module "flex_function_apps" {
  depends_on = [
    azurerm_application_insights.app_insights,
    azapi_resource.dcr
  ]
  source                         = "../modules/tf-module-function-app-flex-consumption"
  for_each                       = { for func in local.flex_function_apps : func.name => func }
  name                           = each.value.name
  resource_group_name            = each.value.resource_group_name
  location                       = var.config.location
  tags                           = var.config.tags
  plan_name                      = each.value.plan_name
  sku_name                       = each.value.sku_name
  os_type                        = each.value.os_type
  storage_account_name           = each.value.storage_account_name
  runtime_name                   = each.value.runtime_name
  runtime_version                = each.value.runtime_version
  maximum_instance_count         = each.value.maximum_instance_count
  instance_memory_in_mb          = each.value.instance_memory_in_mb
  virtual_network_subnet_id      = each.value.virtual_network_subnet_id
  app_insights_connection_string = each.value.app_insights_connection_string
  app_settings                   = each.value.app_settings
}
