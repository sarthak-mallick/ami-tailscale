#!/bin/bash

# Tailscale startup script
# This script configures Tailscale with auth key and routing from user data

LOG_FILE="/var/log/tailscale-startup.log"

log() {
    echo "$(date): $1" | tee -a $LOG_FILE
}

log "Starting Tailscale configuration..."

# Get instance metadata
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)
REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/region)

log "Instance ID: $INSTANCE_ID, Region: $REGION"

# Get user data
USER_DATA=$(curl -s http://169.254.169.254/latest/user-data)

if [ -z "$USER_DATA" ]; then
    log "ERROR: No user data found"
    exit 1
fi

# Parse user data (expecting base64 encoded JSON)
CONFIG=$(echo "$USER_DATA" | base64 -d)

# Extract configuration
TAILSCALE_AUTH_KEY=$(echo "$CONFIG" | jq -r '.tailscale_auth_key // empty')
ADVERTISE_ROUTES=$(echo "$CONFIG" | jq -r '.advertise_routes // empty')
HOSTNAME=$(echo "$CONFIG" | jq -r '.hostname // empty')

if [ -z "$TAILSCALE_AUTH_KEY" ]; then
    log "ERROR: Tailscale auth key not provided in user data"
    exit 1
fi

log "Configuring Tailscale with auth key and routes: $ADVERTISE_ROUTES"

# Start Tailscale daemon if not running
sudo systemctl start tailscaled

# Wait for tailscaled to be ready
sleep 5

# Configure Tailscale
TAILSCALE_CMD="sudo tailscale up --authkey=$TAILSCALE_AUTH_KEY --accept-routes"

if [ ! -z "$ADVERTISE_ROUTES" ]; then
    TAILSCALE_CMD="$TAILSCALE_CMD --advertise-routes=$ADVERTISE_ROUTES"
fi

if [ ! -z "$HOSTNAME" ]; then
    TAILSCALE_CMD="$TAILSCALE_CMD --hostname=$HOSTNAME"
fi

log "Executing: $TAILSCALE_CMD"
eval $TAILSCALE_CMD

if [ $? -eq 0 ]; then
    log "Tailscale configured successfully"
    
    # Enable IP forwarding for routing
    echo 'net.ipv4.ip_forward = 1' | sudo tee -a /etc/sysctl.conf
    echo 'net.ipv6.conf.all.forwarding = 1' | sudo tee -a /etc/sysctl.conf
    sudo sysctl -p
    
    log "IP forwarding enabled"
else
    log "ERROR: Failed to configure Tailscale"
    exit 1
fi

log "Tailscale startup completed successfully"