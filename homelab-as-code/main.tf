# One entry per VM. To add a VM, add an entry here.
locals {
  vms = {
    floci = {
      vm_id  = 110
      name   = "ubu-floci"
      ip     = "192.168.0.110/24"
      cores  = 2
      memory = 2048
      disk   = 20
    }

    rustfs = {
      vm_id  = 111
      name   = "ubu-rustfs"
      ip     = "192.168.0.111/24"
      cores  = 2
      memory = 2048
      disk   = 20
    }
  }
}

# Downloaded once by Proxmox itself, then imported into each VM disk.
resource "proxmox_download_file" "ubuntu_cloud_image" {
  node_name    = var.proxmox_node
  datastore_id = var.image_datastore
  content_type = "import" # the datastore must have "Import" enabled
  url          = "https://cloud-images.ubuntu.com/releases/resolute/release/ubuntu-26.04-server-cloudimg-amd64.img"
  file_name    = "ubuntu-26.04-server-cloudimg-amd64.qcow2" # .img is really qcow2
  overwrite    = false
  upload_timeout = 3600
}

# The empty VM. It stays off until cloud-init is attached below.
resource "proxmox_virtual_environment_vm" "vm" {
  for_each = local.vms

  name      = each.value.name
  node_name = var.proxmox_node
  vm_id     = each.value.vm_id
  machine   = "q35"

  started         = false
  stop_on_destroy = true

  cpu {
    cores = each.value.cores
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = each.value.memory
  }

  network_device {
    bridge = "vmbr0"
  }

  disk {
    datastore_id = var.vm_datastore
    interface    = "scsi0"
    import_from  = proxmox_download_file.ubuntu_cloud_image.id
    size         = each.value.disk
    discard      = "on"
  }

  # Empty drive for the temporary cloud-init ISO.
  cdrom {
    interface = "ide0"
    file_id   = "none"
  }

  boot_order = ["scsi0"]

  serial_device {}

  # Installed by cloud-init below.
  agent {
    enabled = true
  }

  lifecycle {
    ignore_changes = [started]
  }
}

# Base setup only: login, network and guest agent. Apps are installed by Ansible.
resource "proxmox_cloudinit_bootstrap" "vm" {
  for_each = local.vms

  vm_id        = proxmox_virtual_environment_vm.vm[each.key].vm_id
  datastore_id = var.image_datastore

  user_data = "#cloud-config\n${yamlencode({
    users = [{
      name                = var.vm_user
      groups              = ["sudo"]
      shell               = "/bin/bash"
      sudo                = "ALL=(ALL) NOPASSWD:ALL"
      ssh_authorized_keys = [trimspace(var.ssh_public_key)]
    }]
    package_update = true
    packages       = ["qemu-guest-agent"]
    runcmd         = ["systemctl start qemu-guest-agent"]
  })}"

  network_config = yamlencode({
    version = 1
    config = [{
      type        = "physical"
      name        = "eth0"
      mac_address = lower(proxmox_virtual_environment_vm.vm[each.key].network_device[0].mac_address)
      subnets = [{
        type            = "static"
        address         = each.value.ip
        gateway         = var.gateway
        dns_nameservers = var.dns_servers
      }]
    }]
  })

  lifecycle {
    replace_triggered_by = [proxmox_virtual_environment_vm.vm[each.key].id]
  }
}
