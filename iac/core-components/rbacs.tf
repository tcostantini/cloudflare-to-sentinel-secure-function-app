locals {
  rbacs = [
    {
      name                 = "func-storage-blob-data-owner"
      scope                = data.azurerm_storage_account.cloudflare_storage.id
      role_definition_name = "Storage Blob Data Owner"
      principal_id         = module.flex_function_apps["${local.grouping_resource}-001-func"].principal_id
    },
    {
      name                 = "func-log-analytics-contributor"
      scope                = data.azurerm_log_analytics_workspace.sentinel_law.id
      role_definition_name = "Log Analytics Contributor"
      principal_id         = module.flex_function_apps["${local.grouping_resource}-001-func"].principal_id
    },
    {
      name                 = "func-dcr-metrics-publisher"
      scope                = azapi_resource.dcr.id
      role_definition_name = "Monitoring Metrics Publisher"
      principal_id         = module.flex_function_apps["${local.grouping_resource}-001-func"].principal_id
    }

  ]
}


resource "azurerm_role_assignment" "rbacs" {
  depends_on = [
    module.flex_function_apps,
    azapi_resource.dcr
  ]
  for_each             = { for rbac in local.rbacs : rbac.name => rbac }
  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
}