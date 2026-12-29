# Creates the MECHANUS machine on Proxmox: an Ubuntu 24.04 container (LXC).
# Then Ansible sets it up. How to use it: docs/homelab.md
#
# Works with OpenTofu and with Terraform.

terraform {
  required_version = ">= 1.8"
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "0.127.0" # the one it was checked with
    }
  }
}

# The token is not written here: put it in the environment, PROXMOX_VE_API_TOKEN.
provider "proxmox" {
  endpoint = var.proxmox_url
  insecure = var.proxmox_self_signed
}

resource "proxmox_download_file" "ubuntu" {
  node_name    = var.node
  datastore_id = var.template_storage
  content_type = "vztmpl"
  url          = "https://cloud-images.ubuntu.com/minimal/releases/noble/release/ubuntu-24.04-minimal-cloudimg-amd64-root.tar.xz"
  overwrite    = false # a newer image must not rebuild the machine
}

resource "proxmox_virtual_environment_container" "mechanus" {
  node_name     = var.node
  vm_id         = var.id
  description   = "MECHANUS"
  start_on_boot = true

  # Docker runs inside it: it needs nesting. A token can set it only if unprivileged.
  unprivileged = true
  features {
    nesting = true
  }

  cpu {
    cores = var.cores
  }
  memory {
    dedicated = var.memory_mb
    swap      = var.memory_mb / 2
  }
  disk {
    datastore_id = var.disk_storage
    size         = var.disk_gb
  }

  operating_system {
    type             = "ubuntu"
    template_file_id = proxmox_download_file.ubuntu.id
  }

  network_interface {
    name   = "eth0"
    bridge = var.bridge
  }
  initialization {
    hostname = var.name
    ip_config {
      ipv4 {
        address = var.address
        gateway = var.address == "dhcp" ? null : var.gateway
      }
    }
    user_account {
      keys = [trimspace(file(pathexpand(var.ssh_public_key)))]
    }
  }
  wait_for_ip {
    ipv4 = true
  }

  # Projects and sessions live on its disk: do not rebuild it for a new image or SSH key.
  lifecycle {
    ignore_changes = [operating_system[0].template_file_id, initialization[0].user_account]
  }
}

output "address" {
  description = "Address of the machine"
  value       = proxmox_virtual_environment_container.mechanus.ipv4["eth0"]
}

output "next_step" {
  description = "Command that sets it up"
  value       = "cd .. && ansible-playbook -i ${proxmox_virtual_environment_container.mechanus.ipv4["eth0"]}, -u root ansible/playbook.yml"
}
