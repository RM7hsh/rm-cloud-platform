packer {
  required_plugins {
    proxmox = {
      source  = "github.com/hashicorp/proxmox"
      version = "~> 1.2"
    }
  }
}

variable "proxmox_url" {
  type    = string
  default = "https://192.168.7.5:8006/api2/json"
}

variable "proxmox_node" {
  type    = string
  default = "server5"
}

variable "proxmox_token_id" {
  type    = string
  default = "opentofu@pve!iac"
}

variable "proxmox_token_secret" {
  type      = string
  sensitive = true
}

variable "vm_id" {
  type    = number
  default = 6998
}

source "proxmox-clone" "ubuntu_2404_hardened" {
  proxmox_url              = var.proxmox_url
  username                 = var.proxmox_token_id
  token                    = var.proxmox_token_secret
  insecure_skip_tls_verify = true
  node                     = var.proxmox_node

  clone_vm_id          = 6993
  full_clone           = true
  vm_id                = var.vm_id
  vm_name              = "ubuntu-2404-rm-golden"
  template_description = "Packer-built hardened Ubuntu 24.04 LTS Golden Image for RM Cloud Platform"

  cores        = 2
  memory       = 2048
  scsi_controller = "virtio-scsi-single"

  ssh_username         = "user"
  ssh_private_key_file = pathexpand("~/.ssh/id_rsa")
  ssh_timeout          = "5m"
}

build {
  sources = ["source.proxmox-clone.ubuntu_2404_hardened"]

  provisioner "shell" {
    inline = [
      "sudo systemctl stop unattended-upgrades apt-daily.timer apt-daily-upgrade.timer fwupd ModemManager multipathd udisks2 || true",
      "sudo systemctl disable unattended-upgrades apt-daily.timer apt-daily-upgrade.timer fwupd fwupd-refresh.timer ModemManager multipathd multipathd.socket udisks2 || true",
      "sudo sed -i 's/^Prompt=.*/Prompt=never/' /etc/update-manager/release-upgrades || true",
      "sudo sed -i 's|http://archive.ubuntu.com/ubuntu|http://mirror.yandex.ru/ubuntu|g; s|http://security.ubuntu.com/ubuntu|http://mirror.yandex.ru/ubuntu|g' /etc/apt/sources.list.d/ubuntu.sources",
      "sudo apt-get update -y && sudo apt-get install -y qemu-guest-agent curl jq ca-certificates",
      "sudo cloud-init clean --logs",
      "sudo truncate -s 0 /etc/machine-id"
    ]
  }
}
