# To fill in: copy example.tfvars to terraform.tfvars and edit it.

variable "proxmox_url" {
  description = "Address of Proxmox, e.g. https://192.168.1.10:8006"
  type        = string
}

variable "proxmox_self_signed" {
  description = "true if Proxmox still has its own certificate (the browser shows a warning)"
  type        = bool
  default     = false
}

variable "node" {
  description = "Name of the Proxmox node, as in the left column of its web page"
  type        = string
}

variable "address" {
  description = "Address of the new machine with its mask, e.g. 192.168.1.50/24, or dhcp"
  type        = string
  default     = "dhcp"
}

variable "gateway" {
  description = "Address of the router; not needed with dhcp"
  type        = string
  default     = null

  validation {
    condition     = var.address == "dhcp" || var.gateway != null
    error_message = "With a fixed address the gateway is needed too."
  }
}

variable "ssh_public_key" {
  description = "File with your public SSH key: it is how Ansible gets in"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

# The rest works as it is on most installations.

variable "id" {
  description = "Number of the container; empty: the first free one"
  type        = number
  default     = null
}

variable "name" {
  description = "Name of the machine"
  type        = string
  default     = "mechanus"
}

variable "cores" {
  description = "CPU cores"
  type        = number
  default     = 4
}

variable "memory_mb" {
  description = "Memory in MB"
  type        = number
  default     = 8192
}

variable "disk_gb" {
  description = "Disk in GB: projects, dependencies and Docker images"
  type        = number
  default     = 60
}

variable "disk_storage" {
  description = "Proxmox storage for the disk"
  type        = string
  default     = "local-lvm"
}

variable "template_storage" {
  description = "Proxmox storage for the Ubuntu image: it must accept container templates"
  type        = string
  default     = "local"
}

variable "bridge" {
  description = "Network bridge"
  type        = string
  default     = "vmbr0"
}
