locals {
  # Standard parameters
  org               = "org1"
  project           = "cloudflare2sentinel"
  project_shortname = "cf2s"

  resource_group_name       = var.config.resource_group_name
  grouping_resource         = "${local.org}-${var.config.location_shortname}-${local.project}-${var.config.environment_shortname}"
  grouping_resource_dcr     = "${local.org}-${var.config.location_shortname}-${local.project_shortname}-${var.config.environment_shortname}"
  grouping_resource_storage = "${local.org}${var.config.location_shortname}${local.project_shortname}${var.config.environment_shortname}"
}
