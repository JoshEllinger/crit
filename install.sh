#!/usr/bin/env bash
# Install crit — inline code review for AI agent workflows
# Usage: curl -fsSL https://github.com/JoshEllinger/crit/releases/latest/download/install.sh | sh
# Custom dir: INSTALL_DIR=~/.local/bin curl -fsSL ... | sh
set -euo pipefail

REPO="JoshEllinger/crit"
INSTALL_DIR="${INSTALL_DIR:-/usr/local/bin}"
BINARY="crit"

# Detect OS and arch
OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
  Linux)
    case "$ARCH" in
      x86_64)  ASSET="crit-linux-amd64" ;;
      aarch64) ASSET="crit-linux-arm64" ;;
      *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
    esac
    ;;
  Darwin)
    case "$ARCH" in
      arm64)   ASSET="crit-darwin-arm64" ;;
      x86_64)  ASSET="crit-darwin-amd64" ;;
      *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
    esac
    ;;
  *)
    echo "Unsupported OS: $OS"
    echo "On Windows, use WSL and run this script inside the Linux environment."
    exit 1
    ;;
esac

# Get latest release tag if not specified
VERSION="${VERSION:-}"
if [ -z "$VERSION" ]; then
  # /releases/latest redirects to /releases/tag/<tag>. Read the tag from the redirect:
  # unlike api.github.com (60 unauthenticated calls per hour per IP, shared by an
  # office or VPN), it is not rate limited, so this keeps working for everyone.
  LATEST_URL="$(curl -fsSIL -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest" || true)"
  VERSION="${LATEST_URL##*/tag/}"
  case "$VERSION" in
    v[0-9]*) ;;
    *) VERSION="" ;;
  esac
fi

if [ -z "$VERSION" ]; then
  echo "Could not determine latest version. Set VERSION= to install a specific version."
  exit 1
fi

URL="https://github.com/${REPO}/releases/download/${VERSION}/${ASSET}"

echo "Installing crit ${VERSION} (${ASSET}) to ${INSTALL_DIR}/${BINARY}"

# Download
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
curl -fsSL "$URL" -o "$TMP"
chmod +x "$TMP"

# Install (may need sudo)
if [ -w "$INSTALL_DIR" ]; then
  mv "$TMP" "${INSTALL_DIR}/${BINARY}"
else
  echo "Writing to ${INSTALL_DIR} requires sudo..."
  sudo mv "$TMP" "${INSTALL_DIR}/${BINARY}"
fi

# macOS: re-sign with local ad-hoc signature so macOS 15+ doesn't block the binary
if [ "$OS" = "Darwin" ] && command -v codesign >/dev/null 2>&1; then
  codesign --force --sign - "${INSTALL_DIR}/${BINARY}" 2>/dev/null || true
fi

echo "Installed: $(${INSTALL_DIR}/${BINARY} --version)"
