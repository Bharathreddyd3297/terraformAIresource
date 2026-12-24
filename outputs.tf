output "resource_group_name" {
  description = "Resource group containing the Azure OpenAI account."
  value       = local.resource_group.name
}

output "openai_account_name" {
  description = "Name of the Azure OpenAI account."
  value       = azurerm_cognitive_account.openai.name
}

output "openai_endpoint" {
  description = "Endpoint URL for the Azure OpenAI account."
  value       = azurerm_cognitive_account.openai.endpoint
}

output "openai_deployment_names" {
  description = "Names of the model deployments (use these as the model/deployment name in API calls)."
  value       = [for d in azurerm_cognitive_deployment.this : d.name]
}

output "openai_primary_key" {
  description = "Primary API key. Sensitive: view with `terraform output -raw openai_primary_key`."
  value       = azurerm_cognitive_account.openai.primary_access_key
  sensitive   = true
}
