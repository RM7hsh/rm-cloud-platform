provider "proxmox" {
  alias     = "pve5"
  endpoint  = var.pve5_endpoint
  api_token = var.pve5_api_token
  insecure  = true
}

provider "proxmox" {
  alias     = "pve6"
  endpoint  = var.pve6_endpoint
  api_token = var.pve6_api_token
  insecure  = true
}
