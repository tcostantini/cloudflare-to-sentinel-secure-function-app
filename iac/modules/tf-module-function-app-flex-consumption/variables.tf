variable "name" {
  type        = string
  description = "The name of the function app."
}

variable "resource_group_name" {
  type        = string
  description = "The name of the resource group in which to create the function app."
}

variable "location" {
  type        = string
  description = "The Azure region in which to create the function app."
}

variable "storage_account_name" {
  type        = string
  description = "The name of the storage account to use for the function app."
}

variable "runtime_name" {
  type        = string
  description = "The runtime name for the function app (e.g., 'dotnet', 'node', etc.)."
}

variable "runtime_version" {
  type        = string
  description = "The runtime version for the function app (e.g., '3.1', '4.0', etc.)."
}

variable "maximum_instance_count" {
  type        = number
  description = "The maximum number of instances for the function app."
}

variable "instance_memory_in_mb" {
  type        = number
  description = "The memory allocated for each instance of the function app in MB."
}

variable "virtual_network_subnet_id" {
  type        = string
  description = "The ID of the virtual network subnet to which the function app should be connected."
  default     = null
}

variable "app_insights_connection_string" {
  type        = string
  description = "The connection string for Application Insights."
}

variable "app_settings" {
  type        = map(string)
  description = "Additional application settings for the function app."
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "A map of tags to assign to the function app and its resources."
  default     = {}
}

variable "plan_name" {
  type        = string
  description = "The name of the service plan."
}

variable "sku_name" {
  type        = string
  description = "The SKU name for the service plan (e.g., 'Y1', 'Y2', etc.)."
}

variable "os_type" {
  type        = string
  description = "The operating system type for the service plan (e.g., 'Linux', 'Windows')."
}
