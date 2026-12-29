variable "proxmox_endpoint" {
  type        = string
  description = "Proxmox VE API endpoint URL"
  default     = "https://192.168.0.102:8006"
}

variable "proxmox_node" {
  type        = string
  description = "Node name"
  default     = "sakoracorp"
}

variable "image_datastore" {
  type        = string
  description = "File storage for the cloud image (needs the Import content type)"
  default     = "iso-and-backups"
}

variable "vm_datastore" {
  type        = string
  description = "Storage for VM disks and cloud-init drives"
  default     = "local-lvm"
}

variable "gateway" {
  type        = string
  description = "LAN gateway"
  default     = "192.168.0.1"
}

variable "dns_servers" {
  type        = list(string)
  description = "DNS servers for the VMs"
  default     = ["192.168.0.204", "1.1.1.1"]
}

variable "vm_user" {
  type        = string
  description = "User created by cloud-init"
  default     = "sakora"
}

variable "ssh_public_key" {
  type        = string
  description = "SSH public key for the cloud-init user"
}
