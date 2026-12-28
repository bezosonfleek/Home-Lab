# homelab-as-code

Terraform + cloud-init on Proxmox VE. Terraform and cloud-init create VMs you can log in to, with no installer screens. Ansible installs the services.

| VM | ID | IP | Service |
|---|---|---|---|
| `ubu-floci` | 110 | 192.168.0.110 | Floci (local AWS emulator): `:4566` |
| `ubu-rustfs` | 111 | 192.168.0.111 | RustFS (S3 storage): API `:9000`, console `:9001` |

Each VM gets 2 cores, 2 GB RAM, a 20 GB disk, the QEMU guest agent and SSH key login as `sakora`. Docker and the services come from the Ansible playbooks.

## How it works

1. Proxmox downloads the Ubuntu 26.04 cloud image (a pre-installed disk, not the installer ISO).
2. Terraform creates each VM from that image, powered off.
3. `proxmox_cloudinit_bootstrap` attaches a temporary cloud-init ISO, starts the VM, waits for setup to finish, then removes the ISO.

## Prerequisites

### Storage

**Datacenter → Storage → `iso-and-backups` → Edit → Content**: enable both **Import** and **ISO image**.

### API token role

**Datacenter → Permissions → Roles**. The role must be assigned at path `/`.

```
Datastore.AllocateSpace  Datastore.AllocateTemplate  Datastore.Audit
Sys.Audit  Sys.Modify  SDN.Use
VM.Allocate  VM.Audit  VM.PowerMgmt
VM.Config.CDROM  VM.Config.CPU  VM.Config.Cloudinit  VM.Config.Disk
VM.Config.HWType  VM.Config.Memory  VM.Config.Network  VM.Config.Options
VM.GuestAgent.Audit  VM.GuestAgent.FileRead
```

`Sys.Modify` is broad (it can change node settings), so guard the token secret.

### Workstation

- Terraform 1.6 or newer
- Ansible, plus `ansible-galaxy collection install community.docker`
- An SSH key at `~/.ssh/homelab` (create one with `ssh-keygen -t ed25519 -f ~/.ssh/homelab`)

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars
vi terraform.tfvars
export PROXMOX_VE_API_TOKEN='user@pve!token-name=secret'

terraform init
terraform plan
terraform apply -parallelism=1
```

| Variable in `terraform.tfvars` | Purpose |
|---|---|
| `ssh_public_key` | Contents of `~/.ssh/homelab.pub` |

Connect with `ssh -i ~/.ssh/homelab sakora@192.168.0.110` or `ssh -i ~/.ssh/homelab sakora@192.168.0.111`.

Then install the services:

```bash
ansible-playbook -i inventory.ini floci-setup.yml
ansible-playbook -i inventory.ini rustfs-setup.yml   # asks for the RustFS keys
```

After rebuilding a VM, clear its old SSH host key first: `ssh-keygen -R 192.168.0.110` (or `.111`).

## Changing things

- **Add a VM:** add an entry to `locals.vms` in `main.tf`. Then add it to `inventory.ini` and write a playbook for it.
- **Change a service:** edit its playbook and run it again.
- **Change the base setup** (cloud-init runs only once): rebuild the VM. **This deletes its data.**

  ```bash
  terraform apply -replace='proxmox_virtual_environment_vm.vm["floci"]'
  ```

- **Remove everything:** `terraform destroy`

## Troubleshooting

| Error or symptom | Fix |
|---|---|
| Prompted for `var.…` | A value is missing from `terraform.tfvars` |
| `HTTP 403 ... Permission check failed` on image download | Add `Sys.Audit` and `Sys.Modify` to the role |
| `not configured for content-type 'import'` | Enable **Import** on the storage |
| Stuck on `Still creating...` for the bootstrap | Watch the VM console; on the VM, check `/var/log/cloud-init-output.log` |

## Security notes

- Never commit `terraform.tfvars`, state files or saved plans. They can contain secrets.
- RustFS keys are stored in a root-only file on its VM.
- Floci has access to the VM's Docker socket (effectively root on that VM). Keep it on the LAN.
- The services use plain HTTP.
- Container images use the `latest` tag. Pin versions for repeatable builds.
- Move the RustFS VM into its own Terraform project with separate state, so the state backend isn't managed by the state it stores.
