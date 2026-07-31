# Copy this file to "example.auto.pkrvars.hcl" (or any *.auto.pkrvars.hcl name)
# and fill in your real values. Do NOT commit the filled-in version to git.
# Secrets (client_secret) are better left as environment variables:
#   export ARM_CLIENT_ID="..."
#   export ARM_CLIENT_SECRET="..."
#   export ARM_SUBSCRIPTION_ID="..."
#   export ARM_TENANT_ID="..."

location            = "East US"
resource_group_name = "EUSHUBImageMGMTRG"

build_vm_size = "Standard_D2s_v7"

managed_image_name = "ubuntu2404-hardened-q326"

gallery_name                = "cttoneimagegallery"
gallery_image_name          = "Ubuntu2404LTS"
gallery_image_version       = "1.0.0"
gallery_replication_regions = ["East US"]

tags = {
  OS          = "Ubuntu-24.04-LTS"
  Hardened    = "true"
  BuiltBy     = "Packer"
  Environment = "Golden-Image"
}
