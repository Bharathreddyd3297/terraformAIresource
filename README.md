# Azure OpenAI with Terraform

This project creates an **Azure OpenAI** resource and one or more **model deployments** (for example `gpt-4o-mini`) in Azure using Terraform. Every setting is a variable, so you can reuse it for your own subscription, region and models without changing the code.

## What gets created

| Resource | Description |
|---|---|
| Resource group | `rg-<prefix>-<environment>-openai` (optional: you can use an existing one) |
| Azure OpenAI account | `oai-<prefix>-<environment>-<random>` with a system-assigned managed identity |
| Model deployment(s) | One per entry in `model_deployments` (default: `gpt-4o-mini`) |

## Project structure

```
.
├── versions.tf                 # Terraform and provider versions, provider config
├── variables.tf                # All input variables with defaults and descriptions
├── main.tf                     # Resource group, Azure OpenAI account, model deployments
├── outputs.tf                  # Endpoint, account name, deployment names, API key
├── terraform.tfvars.example    # Example values: copy to terraform.tfvars
└── .gitignore                  # Keeps state files and your tfvars out of git
```

## Prerequisites

1. [Terraform](https://developer.hashicorp.com/terraform/install) 1.5 or later
2. [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli)
3. An Azure subscription where you can create resources (Contributor role or higher)
4. Quota for the model you want in your chosen region. Check this in the Azure AI Foundry portal under **Quotas**, and see [model availability by region](https://learn.microsoft.com/azure/ai-services/openai/concepts/models).

## Quick start

```bash
# 1. Sign in to Azure and choose your subscription
az login
az account set --subscription "<your-subscription-id>"

# 2. Create your own variables file from the example
cp terraform.tfvars.example terraform.tfvars
#    then edit terraform.tfvars (subscription_id, prefix, location, models...)

# 3. Deploy
terraform init
terraform plan
terraform apply
```

On Windows PowerShell, use `Copy-Item terraform.tfvars.example terraform.tfvars` for step 2.

Instead of putting `subscription_id` in `terraform.tfvars`, you can set an environment variable:

```bash
export ARM_SUBSCRIPTION_ID="<your-subscription-id>"      # bash
$env:ARM_SUBSCRIPTION_ID = "<your-subscription-id>"      # PowerShell
```

## Variables

| Name | Description | Default |
|---|---|---|
| `subscription_id` | Azure subscription ID. If null, `ARM_SUBSCRIPTION_ID` is used. | `null` |
| `prefix` | Short name prefix (2-10 lowercase letters/numbers). | `"demo"` |
| `environment` | Environment name, e.g. dev, test, prod. | `"dev"` |
| `location` | Azure region. | `"eastus"` |
| `create_resource_group` | Create a new resource group (`true`) or use an existing one (`false`). | `true` |
| `resource_group_name` | Resource group name. Required when `create_resource_group = false`. | `null` (generated) |
| `openai_sku_name` | Azure OpenAI account SKU. | `"S0"` |
| `public_network_access_enabled` | Allow access from public networks. | `true` |
| `local_auth_enabled` | Allow API key auth. Set `false` to require Entra ID only. | `true` |
| `allowed_ip_ranges` | IPs/CIDRs allowed to call the endpoint. Empty = no restriction. | `[]` |
| `model_deployments` | Map of model deployments (see below). | `gpt-4o-mini` |
| `tags` | Tags applied to all resources. | `project`, `managed_by` |

### Model deployments

The map key is the deployment name your apps will call:

```hcl
model_deployments = {
  "gpt-4o-mini" = {
    model_name    = "gpt-4o-mini"
    model_version = "2024-07-18"
    sku_name      = "GlobalStandard"   # GlobalStandard, Standard, DataZoneStandard...
    capacity      = 10                 # in thousands of tokens per minute (10 = 10K TPM)
  }
  "text-embedding-3-small" = {
    model_name    = "text-embedding-3-small"
    model_version = "1"
    sku_name      = "Standard"
    capacity      = 10
  }
}
```

Model names, versions and deployment types differ by region. If `apply` fails with a quota or "model not supported" error, change the region, version, SKU or capacity.

## Outputs

| Name | Description |
|---|---|
| `resource_group_name` | Resource group name |
| `openai_account_name` | Azure OpenAI account name |
| `openai_endpoint` | Endpoint URL, e.g. `https://oai-demo-dev-abc12.openai.azure.com/` |
| `openai_deployment_names` | Deployment names to use in API calls |
| `openai_primary_key` | API key (sensitive) |

To see the API key:

```bash
terraform output -raw openai_primary_key
```

## Test the deployment

```bash
ENDPOINT=$(terraform output -raw openai_endpoint)
KEY=$(terraform output -raw openai_primary_key)

curl "${ENDPOINT}openai/deployments/gpt-4o-mini/chat/completions?api-version=2024-10-21" \
  -H "Content-Type: application/json" \
  -H "api-key: ${KEY}" \
  -d '{"messages":[{"role":"user","content":"Say hello"}]}'
```

## Clean up

To delete everything this project created:

```bash
terraform destroy
```

## Notes for teams

- **Do not commit** `terraform.tfvars` or `*.tfstate` files. The state file contains the API key in plain text. `.gitignore` already excludes them.
- For shared use, store state remotely, for example in an Azure Storage account. Add a `backend.tf` like this:

  ```hcl
  terraform {
    backend "azurerm" {
      resource_group_name  = "rg-terraform-state"
      storage_account_name = "<unique-storage-account>"
      container_name       = "tfstate"
      key                  = "azure-openai.tfstate"
    }
  }
  ```

- For production, consider `local_auth_enabled = false` (Entra ID only), `allowed_ip_ranges` or private endpoints, and Key Vault for secrets.
