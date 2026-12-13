locals {
  pve5_k8s_vms = {
    for k, v in var.k8s_nodes : k => v if v.proxmox_node == "server5"
  }
  pve6_k8s_vms = {
    for k, v in var.k8s_nodes : k => v if v.proxmox_node == "server6"
  }
}

module "pve5_k8s" {
  for_each = local.pve5_k8s_vms
  source   = "../modules/proxmox-vm"
  providers = {
    proxmox = proxmox.pve5
  }

  node_name         = "server5"
  vm_id             = each.value.vm_id
  name              = each.key
  template_id       = var.template_id
  cores             = each.value.cores
  memory_mb         = each.value.memory_mb
  disk_gb           = each.value.disk_gb
  extra_raw_disk_gb = each.value.extra_raw_disk_gb
  ip_cidr           = each.value.ip_cidr
  ssh_public_keys   = var.ssh_public_keys
  tags              = each.value.tags
}

module "pve6_k8s" {
  for_each = local.pve6_k8s_vms
  source   = "../modules/proxmox-vm"
  providers = {
    proxmox = proxmox.pve6
  }

  node_name         = "server6"
  vm_id             = each.value.vm_id
  name              = each.key
  template_id       = var.template_id
  cores             = each.value.cores
  memory_mb         = each.value.memory_mb
  disk_gb           = each.value.disk_gb
  extra_raw_disk_gb = each.value.extra_raw_disk_gb
  ip_cidr           = each.value.ip_cidr
  ssh_public_keys   = var.ssh_public_keys
  tags              = each.value.tags
}

data "terraform_remote_state" "core" {
  backend = "local"
  config = {
    path = "../01-core-infra/terraform.tfstate"
  }
}

resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../../ansible/inventory/hosts.yml"
  file_permission = "0644"
  content = templatefile("${path.module}/../templates/inventory.tftpl", {
    core_vms = data.terraform_remote_state.core.outputs.core_vms
    k8s_vms = merge(
      { for k, m in module.pve5_k8s : k => { ip = m.ip_address, vm_id = m.vm_id, node = m.node_name } },
      { for k, m in module.pve6_k8s : k => { ip = m.ip_address, vm_id = m.vm_id, node = m.node_name } }
    )
  })
}
