# No backend block: state stays local, off RustFS.
resource "proxmox_virtual_environment_vm" "rustfs" {
  name      = "ubu-rustfs"
  node_name = "sakoracorp"
  vm_id     = 111
  machine   = "q35"

  started             = false
  stop_on_destroy     = true
  reboot_after_update = false

  cpu {
    cores = 2
    type  = "x86-64-v2-AES"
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
    discard      = "on"
  }

  cdrom {
    interface = "ide0"
    file_id   = "none"
  }

  boot_order = ["scsi0"]

  serial_device {}

  agent {
    enabled = true
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [started]
  }
}
