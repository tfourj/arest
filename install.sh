#!/usr/bin/env bash

set -euo pipefail

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly INSTALL_DIR="${1:-$HOME/.local/bin}"
readonly BUNDLE_DIR="$HOME/.local/share/arest"

startup_file() {
  local login_shell=${SHELL:-}
  login_shell=${login_shell##*/}

  case $login_shell in
    zsh) printf '%s/.zprofile' "$HOME" ;;
    bash) printf '%s/.bash_profile' "$HOME" ;;
    fish) printf '%s/.config/fish/config.fish' "$HOME" ;;
    *) printf '%s/.profile' "$HOME" ;;
  esac
}

configure_path() {
  local profile login_shell=${SHELL:-}
  profile=$(startup_file)
  login_shell=${login_shell##*/}

  if grep -Fq '# >>> arest >>>' "$profile" 2>/dev/null; then
    printf 'PATH configuration already exists in %s\n' "$profile"
    return
  fi

  [[ $login_shell == fish ]] && mkdir -p "$(dirname "$profile")"
  {
    printf '\n# >>> arest >>>\n'
    if [[ $login_shell == fish ]]; then
      printf 'fish_add_path "%s"\n' "$INSTALL_DIR"
    else
      printf 'export PATH="%s:$PATH"\n' "$INSTALL_DIR"
    fi
    printf '# <<< arest <<<\n'
  } >> "$profile"
  printf 'Added %s to PATH in %s\n' "$INSTALL_DIR" "$profile"
}

[[ -f "$SCRIPT_DIR/arest" ]] || {
  printf 'install: arest executable not found next to install.sh\n' >&2
  exit 1
}

mkdir -p "$INSTALL_DIR"
mkdir -p "$BUNDLE_DIR"
install -m 755 "$SCRIPT_DIR/arest" "$BUNDLE_DIR/arest"
mkdir -p "$BUNDLE_DIR/src"
cp -R "$SCRIPT_DIR/src/lib" "$BUNDLE_DIR/src"
printf '#!/usr/bin/env bash\nexec "%s/arest" "$@"\n' "$BUNDLE_DIR" > "$INSTALL_DIR/arest"
chmod 755 "$INSTALL_DIR/arest"

printf 'Installed arest to %s/arest\n' "$INSTALL_DIR"
configure_path
printf 'Restart your terminal or run: exec "%s" -l\n' "${SHELL:-/bin/zsh}"
