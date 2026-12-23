locals {
  ubuntu_iso_file = "iso-and-backups:iso/ubuntu-26.04.1-live-server-amd64.iso"

  vms = {
    floci = {
      vm_id = 110
      name  = "ubu-floci"
    }

    rustfs = {
      vm_id = 111
      name  = "ubu-rustfs"
    }
  }
}

resource "proxmox_virtual_environment_vm" "floci" {
  name      = local.vms["floci"].name
  node_name = var.proxmox_node
  vm_id     = local.vms["floci"].vm_id

  cpu {
    cores = 2
  }

  memory {
    dedicated = 2048
  }

  network_device {
    bridge = "vmbr0"
  }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = 20
  }

  cdrom {
    interface = "ide2"
    file_id   = local.ubuntu_iso_file
  }

  initialization {
    datastore_id = "local-lvm"
  }
}