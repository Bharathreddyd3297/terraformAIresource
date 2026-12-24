locals {
  base_name = "${var.prefix}-${var.environment}"

  resource_group_name = coalesce(var.resource_group_name, "rg-${local.base_name}-openai")

  resource_group = var.create_resource_group ? azurerm_resource_group.this[0] : data.azurerm_resource_group.existing[0]

  tags = merge(var.tags, { environment = var.environment })
}

# Random suffix keeps the account name and custom subdomain globally unique.
resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

resource "azurerm_resource_group" "this" {
  count    = var.create_resource_group ? 1 : 0
  name     = local.resource_group_name
  location = var.location
  tags     = local.tags
}

data "azurerm_resource_group" "existing" {
  count = var.create_resource_group ? 0 : 1
  name  = local.resource_group_name
}

resource "azurerm_cognitive_account" "openai" {
  name                          = "oai-${local.base_name}-${random_string.suffix.result}"
  location                      = var.location
  resource_group_name           = local.resource_group.name
  kind                          = "OpenAI"
  sku_name                      = var.openai_sku_name
  custom_subdomain_name         = "oai-${local.base_name}-${random_string.suffix.result}"
  public_network_access_enabled = var.public_network_access_enabled
  local_auth_enabled            = var.local_auth_enabled

  dynamic "network_acls" {
    for_each = length(var.allowed_ip_ranges) > 0 ? [1] : []
    content {
      default_action = "Deny"
      ip_rules       = var.allowed_ip_ranges
    }
  }

  identity {
    type = "SystemAssigned"
  }

  tags = local.tags
}

resource "azurerm_cognitive_deployment" "this" {
  for_each = var.model_deployments

  name                 = each.key
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = each.value.model_name
    version = each.value.model_version
  }

  sku {
    name     = each.value.sku_name
    capacity = each.value.capacity
  }
}
