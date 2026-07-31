# Ubuntu 24.04 LTS Hardened Azure Image — Packer (HCL2)

Builds a hardened Ubuntu 24.04 LTS image on Azure and publishes it to **two**
places in the **same resource group**:

1. A **Managed Image** (classic, single-region)
2. An **Azure Compute Gallery** (Shared Image Gallery) image version, replicated
   to whichever regions you list

## Files

```
packer-ubuntu2404/
├── source.pkr.hcl                       # packer/plugin block + azure-arm source + build
├── variables.pkr.hcl                    # all variable declarations
├── scripts/harden.sh                    # CIS-style hardening script
└── example.auto.pkrvars.hcl.sample      # copy -> *.auto.pkrvars.hcl and fill in
```

## Prerequisites

1. **Packer** >= 1.10 installed locally (`packer version`).
2. **Azure resources that must already exist** (Packer does not create these):
   - The resource group (`resource_group_name`)
   - The Azure Compute Gallery (`gallery_name`) inside that RG
   - An Image Definition inside the gallery (`gallery_image_name`) with
     `os_type = Linux`, generation matching your VM size (Gen1/Gen2)
3. **A Service Principal** with `Contributor` (or a scoped custom role) on the
   resource group:
   ```bash
   az ad sp create-for-rbac --name packer-sp \
     --role Contributor \
     --scopes /subscriptions/<sub-id>/resourceGroups/<rg-name>
   ```
   Export the output as environment variables:
   ```bash
   export ARM_CLIENT_ID="<appId>"
   export ARM_CLIENT_SECRET="<password>"
   export ARM_SUBSCRIPTION_ID="<subscription-id>"
   export ARM_TENANT_ID="<tenant>"
   ```

## Setup

```bash
cd packer-ubuntu2404
cp example.auto.pkrvars.hcl.sample myvars.auto.pkrvars.hcl
# edit myvars.auto.pkrvars.hcl with your resource_group_name, gallery_name, etc.

packer init .          # downloads the azure-arm plugin
packer fmt .           # optional, normalizes formatting
packer validate .
```

## Build

```bash
packer build .
```

Packer will:
1. Spin up a temporary Ubuntu 24.04 marketplace VM in your resource group
2. Wait for cloud-init, then upload and run `scripts/harden.sh`
3. Clean the machine and run `waagent -deprovision+user` (generalizes it)
4. Capture the disk as a **Managed Image** in the resource group
5. Also publish an **image version** into your Shared Image Gallery / Image
   Definition, replicated to the regions you specified
6. Delete the temporary build VM, NIC, public IP, and disk automatically

A `manifest.json` is written to the working directory with the resulting
image IDs — useful for downstream automation (e.g., referencing the new
image version in a Terraform VMSS/VM deployment).

## Notes / things to adjust for your environment

- **Gallery image version**: the sample hardcodes `1.0.0`. For repeatable
  builds, bump this each run, or replace the static value in
  `gallery_image_version` with the `local.image_version` (date-based) already
  defined in `source.pkr.hcl` by setting the variable default to `""`.
- **Hardening script**: `scripts/harden.sh` covers SSH lockdown, UFW, fail2ban,
  auditd, sysctl network hardening, password aging/quality, and disabling
  rare filesystem modules. Treat it as a starting baseline — align it with
  your actual CIS Level 1/2 or internal STIG checklist and add
  org-specific items (e.g., AV agent, monitoring agent install, custom certs).
- **Networking**: by default Packer creates a temporary VNet/subnet/public IP
  for the build VM. If your subscription requires building inside an existing
  VNet (no public IP allowed), add `virtual_network_name`,
  `virtual_network_subnet_name`, `virtual_network_resource_group_name` to the
  source block instead of the default behavior.
- **Managed identity option**: if you'd rather not use a Service Principal
  secret, `azure-arm` also supports `use_azure_cli_auth = true` (uses your
  local `az login` session) — good for running from your local system.
