#  Home Lab

A collection of projects, configurations, and experiments from my personal home lab - covering infrastructure automation, self-hosting, networking, security, and more.

---

## 📁 Structure

| Folder | Description |
|---|---|
| [`proxmox-vm-automation/`](proxmox-vm-automation/) | VM creation automation with Terraform & Cloud-Init on Proxmox VE |
| [`proxmox-vm-isolation/`](proxmox-vm-isolation/) | VM Isolation of Linux Mint Host on Proxmox VE using Linux Bridges & NAT routing |
| [`homelab-as-code/`](homelab-as-code/) | Proxmox VMs managed with Terraform, state stored in RustFS |
| [`rustfs-vm/`](rustfs-vm/) | RustFS VM, managed separately with local state |

> More projects will be added as the lab grows.

---

##  Goals

- Build hands-on experience with real infrastructure tooling
- Document solutions to problems encountered along the way
- Serve as a portfolio of practical cloud & DevOps skills

---

##  Notes

- Each subfolder contains its own `README.md` with setup instructions and lessons learned
- Credentials and secrets are never committed 