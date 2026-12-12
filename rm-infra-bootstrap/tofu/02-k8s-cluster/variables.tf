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
