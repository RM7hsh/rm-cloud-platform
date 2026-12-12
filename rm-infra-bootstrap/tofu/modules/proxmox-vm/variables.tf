variable "node_name" {
  type        = string
  description = "Target Proxmox node name (e.g. server5 or server6)"
  validation {
    condition     = contains(["server5", "server6"], var.node_name)
    error_message = "node_name must be server5 or server6."
  }
}

variable "vm_id" {
  type        = number
  description = "Unique Proxmox VMID"
  validation {
    condition     = var.vm_id >= 9100 && var.vm_id <= 9999
    error_message = "vm_id must be within 9100-9999 reserved range."
  }
}

variable "name" {
  type        = string
  description = "VM hostname"
}

variable "template_id" {
  type        = number
  default     = 6993
  description = "Cloud-Init template VMID to clone from"
}

variable "cores" {
  type    = number
  default = 2
}

variable "memory_mb" {
  type    = number
  default = 2048
}

variable "disk_gb" {
  type    = number
  default = 20
}

variable "extra_raw_disk_gb" {
  type        = number
  default     = 0
  description = "Optional unformatted raw disk size in GB (e.g. for Rook-Ceph OSD)"
}

variable "datastore_id" {
  type    = string
  default = "local-lvm"
}

variable "bridge" {
  type    = string
  default = "vmbr0"
}

variable "vlan_id" {
  type    = number
  default = 777
}

variable "ip_cidr" {
  type        = string
  description = "Static IPv4 in CIDR notation (e.g. 192.168.77.233/24)"
  validation {
    condition     = can(cidrhost(var.ip_cidr, 0))
    error_message = "ip_cidr must be a valid IPv4 CIDR."
  }
}

variable "gateway" {
  type    = string
  default = "192.168.77.1"
}

variable "dns_servers" {
  type    = list(string)
  default = ["192.168.77.7"]
}

variable "search_domain" {
  type    = string
  default = "lab.rm.se"
}

variable "ssh_user" {
  type    = string
  default = "user"
}

variable "ssh_public_keys" {
  type        = list(string)
  description = "SSH public keys injected via Cloud-Init"
}

variable "tags" {
  type    = list(string)
  default = ["rm-cloud", "iac"]
}
