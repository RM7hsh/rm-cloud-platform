variable "pve5_endpoint" {
  type    = string
  default = "https://192.168.7.5:8006/"
}

variable "pve6_endpoint" {
  type    = string
  default = "https://192.168.7.6:8006/"
}

variable "pve5_api_token" {
  type      = string
  sensitive = true
}

variable "pve6_api_token" {
  type      = string
  sensitive = true
}

variable "ssh_public_keys" {
  type      = list(string)
  sensitive = false
}

variable "template_id" {
  type    = number
  default = 6993
}

# Declarative K8s Node Scaling Map
# To add a new worker or control-plane node without editing HCL code:
#   1. Append an entry below (example: "k8s-w-04" on server5/server6 with IP 192.168.77.248/24)
#   2. Run: tofu apply
#   3. Run: ansible-playbook ansible/playbooks/02b-scale-add-node.yml
variable "k8s_nodes" {
  description = "Declarative map of Kubernetes cluster nodes across Proxmox hypervisors"
  type = map(object({
    proxmox_node      = string
    vm_id             = number
    cores             = number
    memory_mb         = number
    disk_gb           = number
    extra_raw_disk_gb = number
    ip_cidr           = string
    tags              = list(string)
  }))
  default = {
    "k8s-cp-01" = {
      proxmox_node      = "server5"
      vm_id             = 9201
      cores             = 4
      memory_mb         = 6144
      disk_gb           = 40
      extra_raw_disk_gb = 0
      ip_cidr           = "192.168.77.241/24"
      tags              = ["rm-cloud", "k8s", "control-plane"]
    }
    "k8s-cp-02" = {
      proxmox_node      = "server6"
      vm_id             = 9202
      cores             = 4
      memory_mb         = 6144
      disk_gb           = 40
      extra_raw_disk_gb = 0
      ip_cidr           = "192.168.77.242/24"
      tags              = ["rm-cloud", "k8s", "control-plane"]
    }
    "k8s-cp-03" = {
      proxmox_node      = "server5"
      vm_id             = 9203
      cores             = 4
      memory_mb         = 6144
      disk_gb           = 40
      extra_raw_disk_gb = 0
      ip_cidr           = "192.168.77.243/24"
      tags              = ["rm-cloud", "k8s", "control-plane"]
    }
    "k8s-w-01" = {
      proxmox_node      = "server5"
      vm_id             = 9211
      cores             = 6
      memory_mb         = 16384
      disk_gb           = 50
      extra_raw_disk_gb = 120
      ip_cidr           = "192.168.77.245/24"
      tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
    }
    "k8s-w-02" = {
      proxmox_node      = "server6"
      vm_id             = 9212
      cores             = 6
      memory_mb         = 16384
      disk_gb           = 50
      extra_raw_disk_gb = 120
      ip_cidr           = "192.168.77.246/24"
      tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
    }
    "k8s-w-03" = {
      proxmox_node      = "server6"
      vm_id             = 9213
      cores             = 6
      memory_mb         = 16384
      disk_gb           = 50
      extra_raw_disk_gb = 120
      ip_cidr           = "192.168.77.247/24"
      tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
    }
    # --- Copy-paste example to scale up a 4th worker ---
    # "k8s-w-04" = {
    #   proxmox_node      = "server5"
    #   vm_id             = 9214
    #   cores             = 6
    #   memory_mb         = 16384
    #   disk_gb           = 50
    #   extra_raw_disk_gb = 120
    #   ip_cidr           = "192.168.77.248/24"
    #   tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
    # }
  }
}
