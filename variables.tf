variable "subscription_id" {
  description = "Azure subscription ID to deploy into. Leave null to use the ARM_SUBSCRIPTION_ID environment variable."
  type        = string
  default     = null
}

variable "prefix" {
  description = "Short prefix used to name all resources (lowercase letters and numbers only)."
  type        = string
  default     = "demo"

  validation {
    condition     = can(regex("^[a-z0-9]{2,10}$", var.prefix))
    error_message = "prefix must be 2-10 characters, lowercase letters and numbers only."
  }
}

variable "environment" {
  description = "Environment name, e.g. dev, test, prod."
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region for the resources. Must be a region where Azure OpenAI and your chosen models are available."
  type        = string
  default     = "eastus"
}

variable "create_resource_group" {
  description = "Set to true to create a new resource group, or false to use an existing one named resource_group_name."
  type        = bool
  default     = true
}

variable "resource_group_name" {
  description = "Name of the resource group. If null and create_resource_group is true, a name is generated from prefix and environment."
  type        = string
  default     = null
}

variable "openai_sku_name" {
  description = "SKU for the Azure OpenAI account. S0 is the only standard SKU."
  type        = string
  default     = "S0"
}

variable "public_network_access_enabled" {
  description = "Allow access to the Azure OpenAI endpoint from public networks."
  type        = bool
  default     = true
}

variable "local_auth_enabled" {
  description = "Allow API key authentication. Set to false to require Microsoft Entra ID (Azure AD) authentication only."
  type        = bool
  default     = true
}

variable "allowed_ip_ranges" {
  description = "Optional list of public IPs or CIDR ranges allowed to call the endpoint. Empty list means no IP restriction."
  type        = list(string)
  default     = []
}

variable "model_deployments" {
  description = <<EOT
Map of model deployments to create in the Azure OpenAI account.
The map key is the deployment name your applications will use.
  - model_name    : the OpenAI model, e.g. "gpt-4o-mini", "gpt-4o", "text-embedding-3-small"
  - model_version : the model version, e.g. "2024-07-18"
  - sku_name      : deployment type, e.g. "GlobalStandard", "Standard", "DataZoneStandard"
  - capacity      : throughput in thousands of tokens per minute (TPM), e.g. 10 = 10K TPM
Check model and region availability: https://learn.microsoft.com/azure/ai-services/openai/concepts/models
EOT
  type = map(object({
    model_name    = string
    model_version = string
    sku_name      = optional(string, "GlobalStandard")
    capacity      = optional(number, 10)
  }))
  default = {
    "gpt-4o-mini" = {
      model_name    = "gpt-4o-mini"
      model_version = "2024-07-18"
      sku_name      = "GlobalStandard"
      capacity      = 10
    }
  }
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default = {
    project    = "azure-openai"
    managed_by = "terraform"
  }
}
