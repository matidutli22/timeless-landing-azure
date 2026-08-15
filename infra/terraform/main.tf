locals {
  tags = {
    project     = "timeless-landing"
    environment = var.environment
    managedBy   = "terraform"
  }
  name_suffix = "${var.app_name}-${var.environment}"
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name_suffix}"
  location = var.location
  tags     = local.tags
}

# --- Monitoring -------------------------------------------------------------
resource "azurerm_log_analytics_workspace" "this" {
  name                = "log-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

resource "azurerm_application_insights" "this" {
  name                = "appi-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  workspace_id        = azurerm_log_analytics_workspace.this.id
  application_type    = "web"
  tags                = local.tags
}

# --- Static Web App ---------------------------------------------------------
resource "azurerm_static_web_app" "this" {
  name                = local.name_suffix
  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location
  sku_tier            = "Free"
  sku_size            = "Free"
  tags                = local.tags

  app_settings = {
    APPLICATIONINSIGHTS_CONNECTION_STRING = azurerm_application_insights.this.connection_string
  }
}

resource "azurerm_static_web_app_custom_domain" "this" {
  count             = var.custom_domain == "" ? 0 : 1
  static_web_app_id = azurerm_static_web_app.this.id
  domain_name       = var.custom_domain
  # 'cname-delegation' for subdomains, 'dns-txt-token' for apex domains.
  validation_type = startswith(var.custom_domain, "www.") ? "cname-delegation" : "dns-txt-token"
}

# --- Availability test + alert (optional) -----------------------------------
resource "azurerm_application_insights_standard_web_test" "this" {
  count                   = var.enable_availability_test ? 1 : 0
  name                    = "wt-${var.app_name}"
  resource_group_name     = azurerm_resource_group.this.name
  location                = azurerm_resource_group.this.location
  application_insights_id = azurerm_application_insights.this.id
  geo_locations           = ["emea-nl-ams-azr", "us-va-ash-azr"]
  frequency               = 300
  timeout                 = 30
  enabled                 = true
  tags                    = local.tags

  request {
    url         = "https://${azurerm_static_web_app.this.default_host_name}"
    http_verb   = "GET"
  }

  validation_rules {
    expected_status_code        = 200
    ssl_check_enabled           = true
    ssl_cert_remaining_lifetime = 7
  }
}

resource "azurerm_monitor_metric_alert" "availability" {
  count               = var.enable_availability_test ? 1 : 0
  name                = "alert-availability-${var.app_name}"
  resource_group_name = azurerm_resource_group.this.name
  scopes = [
    azurerm_application_insights_standard_web_test.this[0].id,
    azurerm_application_insights.this.id,
  ]
  description = "Alert when the landing page availability drops."
  severity    = 1

  application_insights_web_test_location_availability_criteria {
    web_test_id           = azurerm_application_insights_standard_web_test.this[0].id
    component_id          = azurerm_application_insights.this.id
    failed_location_count = 1
  }
}
