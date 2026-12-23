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