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
  name      = local.vms.floci.name
  node_name = var.proxmox_node
  vm_id     = local.vms.floci.vm_id

  boot_order = ["scsi0", "net0"]

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 3072
  }

  network_device {
    bridge = "vmbr0"
  }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = 20
  }

  initialization {
    datastore_id = "local-lvm"
  }

  lifecycle {
    ignore_changes = [cdrom]
  }
}