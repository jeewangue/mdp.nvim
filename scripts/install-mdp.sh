#!/usr/bin/env bash
# Install the mdp binary for the mdp.nvim plugin.
#
# Strategy: detect the host triple, fetch the latest GH release tarball +
# its sha256, verify, and install to ~/.local/bin (or ~/.cargo/bin if that
# directory already exists in PATH). On any failure, fall back to
# `cargo install --git`.
#
# Exits 0 on either success path. Exits non-zero only when neither path
# works (e.g., no cargo AND no network).

set -euo pipefail

REPO="jeewangue/mdp-rs"
BIN_NAME="mdp"

detect_triple() {
  local os arch
  os="$(uname -s | tr '[:upper:]' '[:lower:]')"
  arch="$(uname -m)"
  case "$os-$arch" in
    linux-x86_64)                    echo "x86_64-unknown-linux-gnu" ;;
    darwin-arm64|darwin-aarch64)      echo "aarch64-apple-darwin" ;;
    *)                               echo "" ;;
  esac
}

pick_bindir() {
  if [[ ":$PATH:" == *":$HOME/.cargo/bin:"* ]]; then
    echo "$HOME/.cargo/bin"
  else
    mkdir -p "$HOME/.local/bin"
    echo "$HOME/.local/bin"
  fi
}

fetch_binary() {
  local triple="$1"
  local tag tmp archive sidecar url sha_url

  if command -v gh >/dev/null 2>&1; then
    tag="$(gh release view --repo "$REPO" --json tagName --jq .tagName 2>/dev/null)"
  elif command -v jq >/dev/null 2>&1; then
    tag="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
           | jq -r .tag_name)"
  else
    tag="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
           | grep -oE '"tag_name"[[:space:]]*:[[:space:]]*"[^"]+"' \
           | head -1 | cut -d'"' -f4)"
  fi
  if [[ -z "$tag" || "$tag" == "null" ]]; then
    echo "install-mdp: could not resolve latest tag" >&2
    return 1
  fi

  if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([-+][A-Za-z0-9.-]+)?$ ]]; then
    echo "install-mdp: refusing suspicious tag value: $tag" >&2
    return 1
  fi

  archive="${BIN_NAME}-${tag}-${triple}.tar.gz"
  sidecar="${BIN_NAME}-${tag}-${triple}.sha256"
  url="https://github.com/${REPO}/releases/download/${tag}/${archive}"
  sha_url="https://github.com/${REPO}/releases/download/${tag}/${sidecar}"

  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT

  curl -fsSL -o "$tmp/$archive" "$url" || return 1
  curl -fsSL -o "$tmp/$sidecar" "$sha_url" || return 1

  if ! head -c 2 "$tmp/$archive" | od -An -tx1 | tr -d ' \n' | grep -q '^1f8b'; then
    echo "install-mdp: $archive is not gzip — captive portal or proxy?" >&2
    return 1
  fi

  (cd "$tmp" && { sha256sum -c "$sidecar" 2>/dev/null \
                  || shasum -a 256 -c "$sidecar" 2>/dev/null; }) || {
    echo "install-mdp: sha256 mismatch for $tag/$triple" >&2
    return 1
  }

  tar --no-same-owner -xzf "$tmp/$archive" -C "$tmp" -- "${BIN_NAME}" 2>/dev/null || {
    echo "install-mdp: tarball missing ${BIN_NAME} entry" >&2
    return 1
  }

  local bindir
  bindir="$(pick_bindir)"
  install -m 0755 "$tmp/${BIN_NAME}" "$bindir/${BIN_NAME}"
  echo "install-mdp: installed $tag binary for $triple to $bindir"
}

cargo_fallback() {
  if ! command -v cargo >/dev/null 2>&1; then
    echo "install-mdp: no cargo and binary path failed — install rustup first" >&2
    return 2
  fi
  echo "install-mdp: falling back to cargo install --git"
  cargo install --git "https://github.com/${REPO}" --locked

  if ! command -v "$BIN_NAME" >/dev/null 2>&1; then
    echo "install-mdp: warning — $BIN_NAME not on \$PATH. Add this to your shell rc:" >&2
    echo "  export PATH=\"\$HOME/.cargo/bin:\$PATH\"" >&2
  fi
}

main() {
  if command -v "$BIN_NAME" >/dev/null 2>&1; then
    echo "install-mdp: $BIN_NAME at $(command -v "$BIN_NAME") — checking for newer release"
  fi

  local triple
  triple="$(detect_triple)"
  if [[ -n "$triple" ]] && fetch_binary "$triple"; then
    return 0
  fi
  cargo_fallback
}

main "$@"
