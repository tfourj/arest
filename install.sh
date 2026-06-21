#!/usr/bin/env bash

set -euo pipefail

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly INSTALL_DIR="${1:-$HOME/.local/bin}"

[[ -f "$SCRIPT_DIR/arest" ]] || {
  printf 'install: arest executable not found next to install.sh\n' >&2
  exit 1
}

mkdir -p "$INSTALL_DIR"
install -m 755 "$SCRIPT_DIR/arest" "$INSTALL_DIR/arest"

printf 'Installed arest to %s/arest\n' "$INSTALL_DIR"
case ":$PATH:" in
  *":$INSTALL_DIR:"*) ;;
  *) printf 'Add this directory to your PATH, then restart your terminal:\n  export PATH="%s:$PATH"\n' "$INSTALL_DIR" ;;
esac
