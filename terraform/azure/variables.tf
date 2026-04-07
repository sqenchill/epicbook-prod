variable "location" {
  default = "westus3"
}

variable "resource_group_name" {
  default = "rg-epicbook-prod"
}

variable "vnet_name" {
  default = "vnet-epicbook-prod"
}

variable "subnet_name" {
  default = "subnet-epicbook-prod"
}

variable "nsg_name" {
  default = "nsg-epicbook-prod"
}

variable "public_ip_name" {
  default = "pip-epicbook-prod"
}

variable "nic_name" {
  default = "nic-epicbook-prod"
}

variable "vm_name" {
  default = "vm-epicbook-prod"
}

variable "admin_username" {
  default = "azureuser"
}

variable "vm_size" {
  default = "Standard_B2ats_v2"
}

variable "public_key_path" {
  default = "~/.ssh/id_rsa_azure.pub"
}