variable "region" {
  description = "AWS region for every lab resource"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Keep this Free Tier eligible (t3.micro or t2.micro, depending on region/account)"
  type        = string
  default     = "t3.micro"
}

variable "my_ip_cidr" {
  description = "Your public IP in CIDR form, e.g. 203.0.113.10/32. Only this IP may SSH in."
  type        = string
}

variable "public_key_path" {
  description = "Path to your SSH public key"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "github_repo_url" {
  description = "Your devops-lab repo, cloned on the instance at boot"
  type        = string
}
