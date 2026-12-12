locals {
  pve5_k8s_vms = {
    "k8s-cp-01" = {
      vm_id             = 9201
      cores             = 4
      memory_mb         = 4096
      disk_gb           = 40
      extra_raw_disk_gb = 0
      ip_cidr           = "192.168.77.241/24"
      tags              = ["rm-cloud", "k8s", "control-plane"]
    }
    "k8s-cp-03" = {
      vm_id             = 9203
      cores             = 4
      memory_mb         = 4096
      disk_gb           = 40
      extra_raw_disk_gb = 0
      ip_cidr           = "192.168.77.243/24"
      tags              = ["rm-cloud", "k8s", "control-plane"]
    }
    "k8s-w-01" = {
      vm_id             = 9211
      cores             = 6
      memory_mb         = 12288
      disk_gb           = 50
      extra_raw_disk_gb = 120
      ip_cidr           = "192.168.77.245/24"
      tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
    }
  }

  pve6_k8s_vms = {
    "k8s-cp-02" = {
      vm_id             = 9202
      cores             = 4
      memory_mb         = 4096
      disk_gb           = 40
      extra_raw_disk_gb = 0
      ip_cidr           = "192.168.77.242/24"
      tags              = ["rm-cloud", "k8s", "control-plane"]
    }
    "k8s-w-02" = {
      vm_id             = 9212
      cores             = 6
      memory_mb         = 12288
      disk_gb           = 50
      extra_raw_disk_gb = 120
      ip_cidr           = "192.168.77.246/24"
      tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
    }
    "k8s-w-03" = {
      vm_id             = 9213
      cores             = 6
      memory_mb         = 12288
      disk_gb           = 50
      extra_raw_disk_gb = 120
      ip_cidr           = "192.168.77.247/24"
      tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
    }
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
