# Tailscale AMI Builder

Build a custom Ubuntu 24.04 LTS AMI with Tailscale VPN pre-installed for accessing private EKS clusters.

## Prerequisites

- [Packer](https://www.packer.io/downloads) installed
- AWS CLI configured
- Tailscale account

## Quick Start

### 1. Clone Repository
```bash
git clone https://github.com/your-org/ami-tailscale.git
cd ami-tailscale
```

### 2. Create Required Files
```bash
mkdir -p scripts systemd
# Create files: scripts/tailscale-startup.sh, systemd/tailscale-startup.service
```

### 3. Build AMI
```bash
# Validate configuration
packer validate packer-tailscale.pkr.hcl

# Build AMI
packer build packer-tailscale.pkr.hcl
```

### 4. Verify Build
```bash
aws ec2 describe-images --owners self --filters "Name=name,Values=tailscale-vpn-*"
```

## Configuration Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `aws_region` | `us-east-1` | AWS region |
| `instance_type` | `t3.micro` | Build instance type |
| `ami_name` | `tailscale-vpn` | AMI base name |

## What's Included

- Ubuntu 24.04 LTS base
- Tailscale client (latest)
- Auto-startup systemd service
- kubectl and AWS CLI
- IP forwarding enabled

## Usage

The AMI expects JSON user data:
```json
{
  "tailscale_auth_key": "tskey-auth-your-key",
  "advertise_routes": "10.0.0.0/16",
  "hostname": "vpc-gateway"
}
```

## Troubleshooting

**Build fails:**
```bash
PACKER_LOG=1 packer build packer-tailscale.pkr.hcl
```

**Check Tailscale install:**
```bash
ssh ubuntu@instance "tailscale version"
```

**Service status:**
```bash
ssh ubuntu@instance "systemctl status tailscale-startup"
```