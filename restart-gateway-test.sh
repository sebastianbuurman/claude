#!/usr/bin/env bash
set -euo pipefail

# Restart the OpenClaw gateway and test the connection.
# Usage: ./restart-gateway-test.sh [--url URL] [--token TOKEN] [--timeout SECONDS]

GATEWAY_URL="${OPENCLAW_GATEWAY_URL:-ws://127.0.0.1:18789}"
GATEWAY_TOKEN="${OPENCLAW_GATEWAY_TOKEN:-}"
HEALTH_TIMEOUT=30
MAX_RETRIES=5
RETRY_DELAY=2

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Restart the OpenClaw gateway and verify the connection is healthy.

Options:
  --url URL         Gateway WebSocket URL (default: ws://127.0.0.1:18789)
  --token TOKEN     Gateway authentication token
  --timeout SECS    Health check timeout in seconds (default: 30)
  -h, --help        Show this help message
EOF
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --url)    GATEWAY_URL="$2"; shift 2 ;;
    --token)  GATEWAY_TOKEN="$2"; shift 2 ;;
    --timeout) HEALTH_TIMEOUT="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "Unknown option: $1"; usage ;;
  esac
done

# Verify openclaw is installed
if ! command -v openclaw &>/dev/null; then
  echo "Error: openclaw is not installed. Run setup-openclaw.sh first."
  exit 1
fi

echo "=== OpenClaw Gateway Restart & Connection Test ==="
echo "Gateway URL: $GATEWAY_URL"
echo ""

# Step 1: Stop the gateway
echo "[1/3] Stopping the gateway..."
if openclaw gateway stop 2>/dev/null; then
  echo "  Gateway stopped."
else
  echo "  Gateway was not running or could not be stopped — continuing."
fi

# Brief pause to let the port release
sleep 2

# Step 2: Start the gateway
echo "[2/3] Starting the gateway..."
openclaw gateway start
echo "  Gateway start command issued."

# Step 3: Wait for the gateway to become healthy
echo "[3/3] Testing connection (timeout: ${HEALTH_TIMEOUT}s)..."

HEALTH_ARGS=(health --url "$GATEWAY_URL" --timeout "$((HEALTH_TIMEOUT * 1000))")
if [[ -n "$GATEWAY_TOKEN" ]]; then
  HEALTH_ARGS+=(--token "$GATEWAY_TOKEN")
fi

attempt=0
while (( attempt < MAX_RETRIES )); do
  attempt=$((attempt + 1))
  echo "  Attempt $attempt/$MAX_RETRIES..."

  if openclaw gateway "${HEALTH_ARGS[@]}" 2>/dev/null; then
    echo ""
    echo "=== Gateway is healthy and accepting connections ==="
    # Print detailed status for diagnostics
    openclaw gateway status 2>/dev/null || true
    exit 0
  fi

  if (( attempt < MAX_RETRIES )); then
    echo "  Not ready yet — retrying in ${RETRY_DELAY}s..."
    sleep "$RETRY_DELAY"
    RETRY_DELAY=$((RETRY_DELAY * 2))
  fi
done

echo ""
echo "=== ERROR: Gateway did not become healthy after $MAX_RETRIES attempts ==="
echo "Run 'openclaw doctor' to diagnose the issue."
exit 1
