terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Remote state (recommended for teams / CI). Bootstrap a storage account first,
  # then uncomment. Keeping state remote + locked prevents drift and race conditions.
  #
  # backend "azurerm" {
  #   resource_group_name  = "rg-tfstate"
  #   storage_account_name = "sttfstate<unique>"
  #   container_name       = "tfstate"
  #   key                  = "timeless-landing.tfstate"
  #   use_oidc             = true
  # }
}

provider "azurerm" {
  features {}

  # In CI, authentication comes from GitHub OIDC (no stored secrets):
  # azure/login sets ARM_CLIENT_ID / ARM_TENANT_ID / ARM_SUBSCRIPTION_ID and
  # this flag tells the provider to exchange the GitHub token for an Azure token.
  use_oidc = true
}
