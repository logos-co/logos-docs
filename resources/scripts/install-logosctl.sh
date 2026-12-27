#!/bin/sh
# Install logosctl, per docs/messaging/delivery/run-delivery-node-from-cli.md Step 1.
#
# Downloads a pinned logosctl release for the host OS/arch and installs it.
# Works on Linux (x86_64/aarch64) and macOS (Apple Silicon); on Windows, use
# install-logosctl.ps1. To move to a newer build, bump LOGOSCTL_TAG below.
#   Linux: installed to /usr/local/bin/logosctl when that is writable (run as
#          root or via sudo), otherwise to ~/.local/bin/logosctl. Set
#          LOGOSCTL_BIN_DIR to choose another directory.
#   macOS: installed to ~/.local/logosctl, and PATH is updated in ~/.zshrc.
set -eu

# Pinned tool release.
LOGOSCTL_TAG=${LOGOSCTL_TAG:-0.4.0}

os=$(uname -s)
arch=$(uname -m)
case "$os-$arch" in
  Linux-x86_64)                platform=x86_64-linux ;;
  Linux-aarch64)               platform=aarch64-linux ;;
  Darwin-arm64|Darwin-aarch64) platform=aarch64-macos ;;
  *) echo "unsupported platform: $os/$arch (need Linux x86_64/aarch64 or macOS Apple Silicon)" >&2; exit 1 ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading logosctl $LOGOSCTL_TAG for $platform ..."
curl -fL \
  -o "$tmp/logosctl-$platform.tar.gz" \
  "https://github.com/logos-co/logos-logoscore-cli/releases/download/$LOGOSCTL_TAG/logosctl-$platform.tar.gz"
tar -xzf "$tmp/logosctl-$platform.tar.gz" -C "$tmp"

case "$platform" in
  *-linux)
    if [ -n "${LOGOSCTL_BIN_DIR:-}" ]; then
      bindir=$LOGOSCTL_BIN_DIR
    elif [ -w /usr/local/bin ]; then
      bindir=/usr/local/bin
    else
      bindir=$HOME/.local/bin
    fi
    mkdir -p "$bindir"
    echo "Installing to $bindir/logosctl ..."
    appimage=$(ls "$tmp"/logosctl-*.AppImage)
    install -m755 "$appimage" "$bindir/logosctl"
    case ":$PATH:" in
      *":$bindir:"*) echo "Done. logosctl is on PATH via $bindir." ;;
      *) echo "Done. $bindir is not on PATH: add it, for example with"
         echo "  echo 'export PATH=\"$bindir:\$PATH\"' >> ~/.bashrc" ;;
    esac
    ;;
  *-macos)
    dest="$HOME/.local/logosctl"
    echo "Installing to $dest ..."
    mkdir -p "$HOME/.local"
    rm -rf "$dest"
    mv "$tmp/logosctl-$platform" "$dest"
    line='export PATH="$HOME/.local/logosctl/bin:$PATH"'
    if ! grep -qxF "$line" "$HOME/.zshrc" 2>/dev/null; then
      echo "$line" >> "$HOME/.zshrc"
    fi
    echo "Done. PATH added to ~/.zshrc — open a new shell, or run: source ~/.zshrc"
    ;;
esac
