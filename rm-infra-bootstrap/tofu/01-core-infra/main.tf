locals {
  pve5_core_vms = {
    "lb-01" = {
      vm_id     = 9101
      cores     = 2
      memory_mb = 2048
      disk_gb   = 20
      ip_cidr   = "192.168.77.233/24"
      tags      = ["rm-cloud", "edge", "haproxy"]
    }
    "nora-01" = {
      vm_id     = 9104
      cores     = 4
      memory_mb = 4096
      disk_gb   = 120
      ip_cidr   = "192.168.77.237/24"
      tags      = ["rm-cloud", "cache", "nora"]
    }
    "git-01" = {
      vm_id     = 9105
      cores     = 4
      memory_mb = 6144
      disk_gb   = 80
      ip_cidr   = "192.168.77.238/24"
      tags      = ["rm-cloud", "cicd", "gitea"]
    }
  }

  pve6_core_vms = {
    "lb-02" = {
      vm_id     = 9102
      cores     = 2
      memory_mb = 2048
      disk_gb   = 20
      ip_cidr   = "192.168.77.234/24"
      tags      = ["rm-cloud", "edge", "haproxy"]
    }
    "core-01" = {
      vm_id     = 9103
      cores     = 4
      memory_mb = 6144
      disk_gb   = 40
      ip_cidr   = "192.168.77.236/24"
      tags      = ["rm-cloud", "core", "openbao", "dns"]
    }
    "obs-01" = {
      vm_id     = 9106
      cores     = 6
      memory_mb = 10240
      disk_gb   = 150
      ip_cidr   = "192.168.77.239/24"
      tags      = ["rm-cloud", "observability", "victoria", "grafana"]
    }
    "wiki-01" = {
      vm_id     = 9107
      cores     = 4
      memory_mb = 4096
      disk_gb   = 40
      ip_cidr   = "192.168.77.240/24"
      tags      = ["rm-cloud", "wiki", "bookstack"]
    }
  }
}

module "pve5_core" {
  for_each = local.pve5_core_vms
  source   = "../modules/proxmox-vm"
  providers = {
    proxmox = proxmox.pve5
  }

  node_name       = "server5"
  vm_id           = each.value.vm_id
  name            = each.key
  template_id     = var.template_id
  cores           = each.value.cores
  memory_mb       = each.value.memory_mb
  disk_gb         = each.value.disk_gb
  ip_cidr         = each.value.ip_cidr
  ssh_public_keys = var.ssh_public_keys
  tags            = each.value.tags
}

module "pve6_core" {
  for_each = local.pve6_core_vms
  source   = "../modules/proxmox-vm"
  providers = {
    proxmox = proxmox.pve6
  }

  node_name       = "server6"
  vm_id           = each.value.vm_id
  name            = each.key
  template_id     = var.template_id
  cores           = each.value.cores
  memory_mb       = each.value.memory_mb
  disk_gb         = each.value.disk_gb
  ip_cidr         = each.value.ip_cidr
  ssh_public_keys = var.ssh_public_keys
  tags            = each.value.tags
}
