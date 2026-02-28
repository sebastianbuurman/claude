#!/usr/bin/env bash
set -euo pipefail

# OpenClaw installation and setup script
# Requires: Node.js 22+, npm

echo "=== OpenClaw Setup ==="

# Check Node.js version
NODE_VERSION=$(node --version 2>/dev/null || true)
if [[ -z "$NODE_VERSION" ]]; then
  echo "Error: Node.js is not installed. Install Node.js 22+ first."
  exit 1
fi

NODE_MAJOR=$(echo "$NODE_VERSION" | sed 's/v\([0-9]*\).*/\1/')
if (( NODE_MAJOR < 22 )); then
  echo "Error: Node.js 22+ required, found $NODE_VERSION"
  exit 1
fi
echo "Node.js $NODE_VERSION detected"

# Install OpenClaw
echo "Installing OpenClaw..."
npm install -g openclaw@latest

echo "OpenClaw $(openclaw --version) installed"

# Create required directories
mkdir -p ~/.openclaw/credentials

# Run onboarding
echo ""
echo "Starting OpenClaw onboarding wizard..."
echo "This will configure your AI provider, gateway, and messaging channels."
echo ""
openclaw onboard --install-daemon

# Enable remote control by configuring the gateway to accept LAN connections
# and enabling the control UI dashboard
echo ""
echo "Enabling remote control..."

CONFIG_FILE="$HOME/.openclaw/openclaw.json"

if [[ -f "$CONFIG_FILE" ]]; then
  # Update bind from loopback to lan and enable controlUi
  if command -v jq &>/dev/null; then
    tmp=$(mktemp)
    jq '.gateway.bind = "lan" | .gateway.controlUi = {"enabled": true, "allowInsecureAuth": true}' "$CONFIG_FILE" > "$tmp" && mv "$tmp" "$CONFIG_FILE"
  else
    echo "Installing jq for config editing..."
    npm install -g json5-cli 2>/dev/null || true
    # Use node as a fallback to edit JSON
    node -e "
      const fs = require('fs');
      const cfg = JSON.parse(fs.readFileSync('$CONFIG_FILE', 'utf8'));
      cfg.gateway = cfg.gateway || {};
      cfg.gateway.bind = 'lan';
      cfg.gateway.controlUi = { enabled: true, allowInsecureAuth: true };
      fs.writeFileSync('$CONFIG_FILE', JSON.stringify(cfg, null, 2) + '\n');
    "
  fi
  echo "Remote control enabled (gateway bind=lan, controlUi enabled)"

  # Restart gateway to apply changes
  openclaw gateway restart 2>/dev/null || true
else
  echo "Warning: Config file not found at $CONFIG_FILE"
  echo "Remote control can be enabled after onboarding completes by setting"
  echo "gateway.bind to \"lan\" and gateway.controlUi.enabled to true in $CONFIG_FILE"
fi

echo ""
echo "=== Setup complete ==="
echo "Run 'openclaw doctor' to verify your installation."
echo "If running in a container, start the gateway in the foreground with:"
echo "  openclaw gateway --foreground"
echo ""
echo "Remote control dashboard is available at http://<your-ip>:18789/"
echo "Retrieve the auth token with: openclaw dashboard --no-open"
