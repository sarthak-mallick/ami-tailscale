packer {
  required_plugins {
    amazon = {
      version = ">= 1.2.8"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "ami_name" {
  type    = string
  default = "tailscale-vpn"
}

locals {
  timestamp = regex_replace(timestamp(), "[- TZ:]", "")
}

source "amazon-ebs" "tailscale" {
  ami_name      = "${var.ami_name}-${local.timestamp}"
  instance_type = var.instance_type
  region        = var.aws_region

  source_ami_filter {
    filters = {
      name                = "ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    most_recent = true
    owners      = ["099720109477"] # Canonical
  }

  ssh_username = "ubuntu"

  # Encrypt the EBS volume
  encrypt_boot = true

  tags = {
    Name        = "Tailscale VPN AMI"
    Environment = "production"
    Team        = "your-team"
  }
}

build {
  name = "tailscale-ami"
  sources = [
    "source.amazon-ebs.tailscale"
  ]

  # Update system packages
  provisioner "shell" {
    inline = [
      "sudo apt-get update",
      "sudo apt-get upgrade -y"
    ]
  }

  # Install Tailscale
  provisioner "shell" {
    inline = [
      "curl -fsSL https://tailscale.com/install.sh | sh",
      "sudo systemctl enable tailscaled"
    ]
  }

  # Create tailscale startup script
  provisioner "file" {
    source      = "scripts/tailscale-startup.sh"
    destination = "/tmp/tailscale-startup.sh"
  }

  provisioner "shell" {
    inline = [
      "sudo mv /tmp/tailscale-startup.sh /usr/local/bin/tailscale-startup.sh",
      "sudo chmod +x /usr/local/bin/tailscale-startup.sh"
    ]
  }

  # Create systemd service for tailscale startup
  provisioner "file" {
    source      = "systemd/tailscale-startup.service"
    destination = "/tmp/tailscale-startup.service"
  }

  provisioner "shell" {
    inline = [
      "sudo mv /tmp/tailscale-startup.service /etc/systemd/system/",
      "sudo systemctl enable tailscale-startup.service"
    ]
  }

  # Install additional tools
  provisioner "shell" {
    inline = [
      "sudo apt-get install -y curl wget jq awscli",
      "curl -LO https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl",
      "sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl"
    ]
  }

  # Clean up
  provisioner "shell" {
    inline = [
      "sudo apt-get autoremove -y",
      "sudo apt-get autoclean",
      "sudo rm -rf /var/lib/apt/lists/*"
    ]
  }
}