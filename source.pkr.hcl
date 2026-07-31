packer {
  required_version = ">= 1.16.0"
  required_plugins {
    azure = {
      version = ">= 2.6.3"
      source  = "github.com/hashicorp/azure"
    }
  }
}

locals {
  image_version = formatdate("YYYY.MM.DD", timestamp())
}

source "azure-arm" "ubuntu2404" {
  # ---- Authentication (Service Principal) ----
  client_id       = var.client_id
  client_secret   = var.client_secret
  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id

  # ---- Base image (Ubuntu 24.04 LTS marketplace source) ----
  os_type         = "Linux"
  image_publisher = "canonical"
  image_offer     = "ubuntu-24_04-lts"
  image_sku       = "server"

  # ---- Build VM placement ----
  location                          = var.location
  vm_size                           = var.build_vm_size
  managed_image_resource_group_name = var.resource_group_name

  # ---- Output #1: Managed Image (classic) ----
  managed_image_name = var.managed_image_name

  # ---- Output #2: Shared Image Gallery (Azure Compute Gallery) ----
  shared_image_gallery_destination {
    resource_group       = var.resource_group_name
    gallery_name         = var.gallery_name
    image_name           = var.gallery_image_name
    image_version        = var.gallery_image_version != "" ? var.gallery_image_version : local.image_version
    replication_regions  = var.gallery_replication_regions
    storage_account_type = "Standard_LRS"
  }

  # Ensures the SIG version is not left un-replicated if build fails midway
  shared_image_gallery_replica_count = 1

  azure_tags = var.tags

  # Communicator settings for the temporary build VM
  communicator = "ssh"
  ssh_username = "packer"
  ssh_timeout  = "30m"

  # Azure Linux agent must be present on the base image (it is, on marketplace Ubuntu)
  # and Packer will run waagent -deprovision+user automatically before generalizing.
}

build {
  name    = "ubuntu2404-hardened"
  sources = ["source.azure-arm.ubuntu2404"]

  # ---- 1. Wait for cloud-init to finish before touching the system ----
  provisioner "shell" {
    inline = [
      "echo 'Waiting for cloud-init...'",
      "timeout 300 /bin/bash -c 'until [ -f /var/lib/cloud/instance/boot-finished ]; do sleep 2; done'"
    ]
  }

  # ---- 2. Upload hardening script ----
  provisioner "file" {
    source      = "scripts/harden.sh"
    destination = "/tmp/harden.sh"
  }

  # ---- 3. Run hardening1.sh ----
  provisioner "shell" {
    execute_command = "sudo -S sh -c '{{ .Vars }} bash {{ .Path }}'"
    inline = [
      "chmod +x /tmp/harden.sh",
      "/tmp/harden.sh"
    ]
  }

  # ---- 4. Cleanup + Azure generalization (deprovision) ----
  provisioner "shell" {
    execute_command = "sudo -S sh -c '{{ .Vars }} bash {{ .Path }}'"
    inline = [
      "apt-get clean",
      "rm -rf /tmp/*",
      "rm -f /etc/ssh/ssh_host_*",
      "cloud-init clean --logs --seed || true",
      "waagent -force -deprovision+user && export HISTSIZE=0 && sync"
    ]
  }

  post-processor "manifest" {
    output     = "manifest.json"
    strip_path = true
  }
}
