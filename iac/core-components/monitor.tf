locals {
  law = {
    name                = "${local.grouping_resource}-appi-001-law"
    resource_group_name = local.resource_group_name
    sku                 = "PerGB2018"
    retention_in_days   = 30
  }

  app_insights = {
    name                = "${local.grouping_resource}-001-appi"
    resource_group_name = local.resource_group_name
    application_type    = "web"
  }


  cloudflare_custom_table = {
    name                 = "Cloudflare_CL"
    retentionInDays      = 30
    totalRetentionInDays = 30
  }

  data_collection_rule = {
    name = "${local.grouping_resource_dcr}-001-dcr"
    stream_columns = [
      {
        name        = "TimeGenerated",
        type        = "datetime",
        description = "The time at which the data was generated"
      },
      {
        name        = "ApplicationID",
        type        = "real",
        description = ""
      },
      {
        name        = "CNAMECategoryIDs",
        type        = "string",
        description = ""
      },
      {
        name        = "CNAMECategoryNames",
        type        = "string",
        description = ""
      },
      {
        name        = "ColoCode",
        type        = "string",
        description = ""
      },
      {
        name        = "ColoID",
        type        = "real",
        description = ""
      },
      {
        name        = "CustomResolveDurationMs",
        type        = "real",
        description = ""
      },
      {
        name        = "CustomResolverAddress",
        type        = "string",
        description = ""
      },
      {
        name        = "CustomResolverPolicyID",
        type        = "string",
        description = ""
      },
      {
        name        = "CustomResolverPolicyName",
        type        = "string",
        description = ""
      },
      {
        name        = "CustomResolverResponse",
        type        = "string",
        description = ""
      },
      {
        name        = "Datetime",
        type        = "datetime",
        description = ""
      },
      {
        name        = "DeviceID",
        type        = "string",
        description = ""
      },
      {
        name        = "DeviceName",
        type        = "string",
        description = ""
      },
      {
        name        = "DstIP",
        type        = "string",
        description = ""
      },
      {
        name        = "DstPort",
        type        = "real",
        description = ""
      },
      {
        name        = "Email",
        type        = "string",
        description = ""
      },
      {
        name        = "InitialCategoryIDs",
        type        = "string",
        description = ""
      },
      {
        name        = "InitialCategoryNames",
        type        = "string",
        description = ""
      },
      {
        name        = "IsResponseCached",
        type        = "boolean",
        description = ""
      },
      {
        name        = "Location",
        type        = "string",
        description = ""
      },
      {
        name        = "LocationID",
        type        = "guid",
        description = ""
      },
      {
        name        = "MatchedCategoryIDs",
        type        = "string",
        description = ""
      },
      {
        name        = "MatchedCategoryNames",
        type        = "string",
        description = ""
      },
      {
        name        = "MatchedIndicatorFeedIDs",
        type        = "string",
        description = ""
      },
      {
        name        = "MatchedIndicatorFeedNames",
        type        = "string",
        description = ""
      },
      {
        name        = "Policy",
        type        = "string",
        description = ""
      },
      {
        name        = "PolicyID",
        type        = "guid",
        description = ""
      },
      {
        name        = "Protocol",
        type        = "string",
        description = ""
      },
      {
        name        = "QueryCategoryIDs",
        type        = "string",
        description = ""
      },
      {
        name        = "QueryCategoryNames",
        type        = "string",
        description = ""
      },
      {
        name        = "QueryIndicatorFeedIDs",
        type        = "string",
        description = ""
      },
      {
        name        = "QueryIndicatorFeedNames",
        type        = "string",
        description = ""
      },
      {
        name        = "QueryName",
        type        = "string",
        description = ""
      },
      {
        name        = "QueryNameReversed",
        type        = "string",
        description = ""
      },
      {
        name        = "QuerySize",
        type        = "real",
        description = ""
      },
      {
        name        = "QueryType",
        type        = "real",
        description = ""
      },
      {
        name        = "QueryTypeName",
        type        = "string",
        description = ""
      },
      {
        name        = "RCode",
        type        = "real",
        description = ""
      },
      {
        name        = "RData",
        type        = "string",
        description = ""
      },
      {
        name        = "ResolvedIPCategoryIDs",
        type        = "string",
        description = ""
      },
      {
        name        = "ResolvedIPCategoryNames",
        type        = "string",
        description = ""
      },
      {
        name        = "ResolvedIPs",
        type        = "string",
        description = ""
      },
      {
        name        = "ResolverDecision",
        type        = "string",
        description = ""
      },
      {
        name        = "SrcIP",
        type        = "string",
        description = ""
      },
      {
        name        = "SrcPort",
        type        = "real",
        description = ""
      },
      {
        name        = "TimeZone",
        type        = "string",
        description = ""
      },
      {
        name        = "TimeZoneInferredMethod",
        type        = "string",
        description = ""
      },
      {
        name        = "UserID",
        type        = "string",
        description = ""
      }
    ]
    resource_group_name = local.resource_group_name
    stream_name         = "Custom-Cloudflare_Custom"
  }


  transformKql = "source | project TimeGenerated, ${join(", ", [for col in local.data_collection_rule.stream_columns : col.type == "guid" ? "${col.name}_CF = toguid(${col.name})" : "${col.name}_CF = ${col.name}"
  if(col.name != "TimeGenerated")])}"
}

resource "azurerm_log_analytics_workspace" "law" {
  name                = local.law.name
  location            = var.config.location
  resource_group_name = local.law.resource_group_name
  sku                 = local.law.sku
  retention_in_days   = local.law.retention_in_days
  tags                = var.config.tags
}

resource "azurerm_application_insights" "app_insights" {
  name                = local.app_insights.name
  location            = var.config.location
  resource_group_name = local.app_insights.resource_group_name
  application_type    = local.app_insights.application_type
  workspace_id        = azurerm_log_analytics_workspace.law.id
  tags                = var.config.tags
}

data "azurerm_log_analytics_workspace" "sentinel_law" {
  name                = var.config.sentinel_workspace.name
  resource_group_name = var.config.sentinel_workspace.resource_group_name
}

resource "azapi_resource" "cloudflare_custom_table" {
  name      = local.cloudflare_custom_table.name
  parent_id = data.azurerm_log_analytics_workspace.sentinel_law.id
  type      = "Microsoft.OperationalInsights/workspaces/tables@2022-10-01"
  body = {
    properties = {
      schema = {
        name = local.cloudflare_custom_table.name
        columns = [for column in local.data_collection_rule.stream_columns :
          {
            # We need to add CF as they are custom fields in the custom table (except for TimeGenerated).
            name        = column.name == "TimeGenerated" ? column.name : "${column.name}_CF"
            type        = column.type
            description = column.description
          }
        ]
      }
      retentionInDays      = local.cloudflare_custom_table.retentionInDays
      totalRetentionInDays = local.cloudflare_custom_table.totalRetentionInDays
    }
  }
}

resource "azapi_resource" "dcr" {
  depends_on             = [azapi_resource.cloudflare_custom_table]
  name                   = local.data_collection_rule.name
  parent_id              = data.azurerm_resource_group.rg.id
  type                   = "Microsoft.Insights/dataCollectionRules@2023-03-11"
  location               = var.config.location
  response_export_values = ["properties.immutableId", "properties.endpoints.logsIngestion"]
  body = {
    kind = "Direct"
    properties = {
      streamDeclarations = {
        "${local.data_collection_rule.stream_name}" = {
          columns = [
            for item in local.data_collection_rule.stream_columns : {
              # The stream will contain strings instead of guid. The change will be done in the transformKql
              name = item.name
              type = item.type == "guid" ? "string" : item.type
            }
          ]
        }
      }

      destinations = {
        logAnalytics = [{
          workspaceResourceId = data.azurerm_log_analytics_workspace.sentinel_law.id
          name                = "sentinel-law"
        }]
      }

      dataFlows = [{
        streams      = [local.data_collection_rule.stream_name]
        destinations = ["sentinel-law"]
        outputStream = "Custom-${local.cloudflare_custom_table.name}"
        transformKql = local.transformKql
      }]
    }
  }
}

