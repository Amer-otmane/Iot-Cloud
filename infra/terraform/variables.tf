variable "subscription_id" {
  description = "Your Azure subscription ID (az account show --query id -o tsv)"
  type        = string
}

variable "prefix" {
  description = "Short name used in every resource name"
  type        = string
  default     = "secureiot"
}

variable "location" {
  description = "Azure region. If you get a policy or SKU error, try another one (e.g. westeurope, northeurope)"
  type        = string
  default     = "francecentral"
}

variable "vm_size" {
  description = "Azure VM size. Check regional availability and pricing for your subscription."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key_path" {
  description = "Path to your public SSH key"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "my_ip" {
  description = "Your public IP in CIDR form, e.g. 105.66.12.34/32 (only this IP can SSH in)"
  type        = string
}




# Optional overrides
# location            = "westeurope"
# ssh_public_key_path = "~/.ssh/id_ed25519.pub"
