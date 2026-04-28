variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "tenant_id" {
  type        = string
  description = "Azure AD tenant ID."
}

variable "location" {
  type        = string
  description = "Azure region for all resources (e.g. eastus)."
}

variable "project_name" {
  type        = string
  description = "Prefix for resource naming."
  default     = "private-proxy-demo"
}

variable "ssh_cidr" {
  type        = string
  description = "CIDR allowed to SSH to the public proxy (port 22). Restrict to your public IP/32 for production."
  default     = "0.0.0.0/0"
}

variable "admin_username" {
  type        = string
  description = "Linux admin user on both VMs."
  default     = "azureuser"
}

variable "ssh_public_key" {
  type        = string
  nullable    = true
  default     = null
  description = "SSH public key for the admin user on the proxy VM. If null, a random password is generated and exposed in outputs (lab only)."
}

variable "vm_size" {
  type        = string
  description = "VM size for proxy and backend (e.g. Standard_B1s)."
  default     = "Standard_B1s"
}
