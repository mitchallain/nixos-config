#!/usr/bin/env bash
# rebuild.sh - Rebuild NixOS configuration
#
# Usage: ./rebuild.sh [fractal]
# If no argument provided, auto-detects based on hostname.
# Runs nixos-rebuild as the user with --sudo so SSH-fetched flake inputs
# (sops-secrets, dash, health) can use the user's SSH keys.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

detect_config() {
    case "$(hostname)" in
        fractal) echo "fractal" ;;
        *)       echo "Unknown hostname '$(hostname)', defaulting to fractal" >&2
                 echo "fractal" ;;
    esac
}

CONFIG="${1:-$(detect_config)}"

echo "Rebuilding: ${CONFIG}"
cd "$SCRIPT_DIR"
nixos-rebuild switch --sudo --flake ".#${CONFIG}"
echo "Done."
