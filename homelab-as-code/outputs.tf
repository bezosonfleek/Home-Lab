output "ssh_commands" {
  value = {
    for key, vm in local.vms : key => "ssh ${var.vm_user}@${split("/", vm.ip)[0]}"
  }
}

output "service_urls" {
  value = {
    floci          = "http://${split("/", local.vms.floci.ip)[0]}:4566"
    rustfs_api     = "http://${split("/", local.vms.rustfs.ip)[0]}:9000"
    rustfs_console = "http://${split("/", local.vms.rustfs.ip)[0]}:9001"
  }
}