variable "location" {
  type    = string
  default = "eastus2"
}

variable "alert_email" {
  type = string
}

variable "monthly_budget" {
  description = "En la moneda de tu cuenta"
  type        = number
  default     = 5
}

variable "enable_budget" {
  type    = bool
  default = true
}
