config = {
  environment_shortname = "secops"
  location              = "uksouth"
  location_shortname    = "uks"
  resource_group_name   = "rg-org1-uks-secops-sentinel-01"

  apps_subnet = {
    name                 = "secops-uks-flex-apps-001-snet"
    virtual_network_name = "secops-uks-001-vnet"
    resource_group_name  = "rg-org1-uks-secops-network-01"
  }

  cloudflare_storage = {
    name                = "org1seccloudflare"
    resource_group_name = "rg-org1-uks-secops-sentinel-01"
  }

  sentinel_workspace = {
    name                = "log-org1-uks-secops-sentinel-01"
    resource_group_name = "rg-org1-uks-secops-sentinel-01"
  }

  tags = {
    builtWith      = "terraform"
    techStack      = "security"
    product        = "pdns"
    description    = "Ingestion of CloudFlare logs into Sentinel"
    environment    = "secops"
  }
}
