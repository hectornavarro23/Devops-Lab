variable "location" {
  type    = string
  default = "eastus2"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2ats_v2"

  validation {
    condition     = contains(["Standard_B2ats_v2", "Standard_B2pts_v2", "Standard_B1s"], var.vm_size)
    error_message = "Usa un tamaño gratuito: Standard_B2ats_v2, Standard_B2pts_v2 o Standard_B1s."
  }
}

variable "my_ip_cidr" {
  type = string

  validation {
    condition     = can(cidrnetmask(var.my_ip_cidr)) && endswith(var.my_ip_cidr, "/32")
    error_message = "Usa una sola IP con /32."
  }
}

variable "public_key_path" {
  type    = string
  default = "~/.ssh/id_ed25519.pub"
}

variable "github_repo_url" {
  type = string
}

variable "alert_email" {
  type = string
}
