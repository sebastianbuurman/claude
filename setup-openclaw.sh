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

echo ""
echo "=== Setup complete ==="
echo "Run 'openclaw doctor' to verify your installation."
echo "If running in a container, start the gateway in the foreground with:"
echo "  openclaw gateway --foreground"
