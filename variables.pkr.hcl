# ---------------------------------------------------------------------------
# variables.pkr.hcl
# All values are meant to be supplied via a .auto.pkrvars.hcl file (not
# committed to source control) or via environment variables (PKR_VAR_xxx),
# since several of these are secrets / subscription-specific.
# ---------------------------------------------------------------------------

variable "client_id" {
  type        = string
  description = "Azure Service Principal App (client) ID"
  default     = env("ARM_CLIENT_ID")
}

variable "client_secret" {
  type        = string
  description = "Azure Service Principal secret"
  default     = env("ARM_CLIENT_SECRET")
  sensitive   = true
}

variable "subscription_id" {
  type        = string
  description = "Azure Subscription ID"
  default     = env("ARM_SUBSCRIPTION_ID")
}

variable "tenant_id" {
  type        = string
  description = "Azure Tenant ID"
  default     = env("ARM_TENANT_ID")
}

variable "location" {
  type        = string
  description = "Azure region to build in (build VM + both publish targets)"
  default     = "East US"
}

variable "resource_group_name" {
  type        = string
  description = "Existing resource group that holds the Managed Image AND the Shared Image Gallery"
}

# ---------------------------------------------------------------------------
# Build VM sizing
# ---------------------------------------------------------------------------

variable "build_vm_size" {
  type    = string
  default = "Standard_D2s_v5"
}

# ---------------------------------------------------------------------------
# Managed Image output
# ---------------------------------------------------------------------------

variable "managed_image_name" {
  type        = string
  description = "Name of the Managed Image to create/update"
  default     = "ubuntu2404-hardened-managed"
}

# ---------------------------------------------------------------------------
# Shared Image Gallery output
# ---------------------------------------------------------------------------

variable "gallery_name" {
  type        = string
  description = "Existing Azure Compute Gallery (Shared Image Gallery) name"
}

variable "gallery_image_name" {
  type        = string
  description = "Existing Image Definition name inside the gallery"
  default     = "ubuntu2404-hardened"
}

variable "gallery_image_version" {
  type        = string
  description = "Semantic version to publish, e.g. 1.0.0"
  default     = "1.0.0"
}

variable "gallery_replication_regions" {
  type        = list(string)
  description = "Regions to replicate the gallery image version to"
  default     = ["East US"]
}

# ---------------------------------------------------------------------------
# Tagging
# ---------------------------------------------------------------------------

variable "tags" {
  type = map(string)
  default = {
    OS          = "Ubuntu-24.04-LTS"
    Hardened    = "true"
    BuiltBy     = "Packer"
    Environment = "Golden-Image"
  }
}
