config = {
  environment_shortname = "dev"
  location              = "uksouth"
  location_shortname    = "uks"
  resource_group_name   = "rg-org1-uks-dev-test-01"

  apps_subnet = {
    name                 = "secops-uks-flex-apps-001-snet"
    virtual_network_name = "secops-uks-001-vnet"
    resource_group_name  = "rg-org1-uks-secops-network-01"
  }

  cloudflare_storage = {
    name                = "org1devcloudflare"
    resource_group_name = "rg-org1-uks-dev-test-01"
  }

  sentinel_workspace = {
    name                = "log-org1-uks-dev-pseudosentinel-01"
    resource_group_name = "rg-org1-uks-dev-test-01"
  }

  tags = {
    builtWith   = "terraform"
    Description = "testing cloudflare2sentinel function app"
    environment = "dev"
  }
}
