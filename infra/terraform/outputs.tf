output "static_web_app_name" {
  description = "Name of the Static Web App (used by CI to fetch the deploy token)."
  value       = azurerm_static_web_app.this.name
}

output "default_host_name" {
  description = "Default *.azurestaticapps.net hostname."
  value       = azurerm_static_web_app.this.default_host_name
}

output "resource_group_name" {
  description = "Resource group holding all resources."
  value       = azurerm_resource_group.this.name
}

output "app_insights_connection_string" {
  description = "Application Insights connection string."
  value       = azurerm_application_insights.this.connection_string
  sensitive   = true
}
