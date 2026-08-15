variable "app_name" {
  description = "Base name used to derive resource names."
  type        = string
  default     = "timeless-landing"
}

variable "location" {
  description = "Azure region for the Static Web App (must be SWA-supported)."
  type        = string
  default     = "westeurope"

  validation {
    condition     = contains(["westeurope", "eastus2", "westus2", "centralus", "eastasia"], var.location)
    error_message = "location must be a Static Web Apps supported region."
  }
}

variable "environment" {
  description = "Environment label (dev/staging/prod)."
  type        = string
  default     = "prod"
}

variable "custom_domain" {
  description = "Optional custom domain (e.g. www.timelessai.pro). Empty = skip."
  type        = string
  default     = ""
}

variable "enable_availability_test" {
  description = "Deploy an availability web test + alert."
  type        = bool
  default     = false
}
