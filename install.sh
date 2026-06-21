#!/usr/bin/env bash

set -euo pipefail

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly INSTALL_DIR="${1:-$HOME/.local/bin}"
readonly BUNDLE_DIR="$HOME/.local/share/arest"
readonly TERMINAL_NAME="${TERM_PROGRAM:-${TERM:-Unknown terminal}}"
login_shell_path=${SHELL:-/bin/sh}
readonly LOGIN_SHELL="${login_shell_path##*/}"

if [[ -t 1 && -n ${TERM:-} ]]; then
  readonly RESET=$(tput sgr0)
  readonly BOLD=$(tput bold)
  readonly BLUE=$(tput setaf 4)
  readonly CYAN=$(tput setaf 6)
  readonly GREEN=$(tput setaf 2)
else
  readonly RESET="" BOLD="" BLUE="" CYAN="" GREEN=""
fi

version_from() {
  local core_file=$1
  [[ -f $core_file ]] || return 0
  sed -nE 's/^readonly AREST_VERSION="([0-9]+\.[0-9]+\.[0-9]+)"$/\1/p' "$core_file" | head -n 1
}

print_header() {
  printf '%s%s╭──────────────────────────────────────────╮%s\n' "$BLUE" "$BOLD" "$RESET"
  printf '%s%s│              A R E S T INSTALL           │%s\n' "$BLUE" "$BOLD" "$RESET"
  printf '%s╰──────────────────────────────────────────╯%s\n' "$BLUE" "$RESET"
}

startup_file() {
  case $LOGIN_SHELL in
    zsh) printf '%s/.zprofile' "$HOME" ;;
    bash) printf '%s/.bash_profile' "$HOME" ;;
    fish) printf '%s/.config/fish/config.fish' "$HOME" ;;
    *) printf '%s/.profile' "$HOME" ;;
  esac
}

configure_path() {
  local profile
  profile=$(startup_file)

  if grep -Fq '# >>> arest >>>' "$profile" 2>/dev/null; then
    printf '  PATH:    already configured in %s\n' "$profile"
    return
  fi

  [[ $LOGIN_SHELL == fish ]] && mkdir -p "$(dirname "$profile")"
  {
    printf '\n# >>> arest >>>\n'
    if [[ $LOGIN_SHELL == fish ]]; then
      printf 'fish_add_path "%s"\n' "$INSTALL_DIR"
    else
      printf 'export PATH="%s:$PATH"\n' "$INSTALL_DIR"
    fi
    printf '# <<< arest <<<\n'
  } >> "$profile"
  printf '  PATH:    added %s in %s\n' "$INSTALL_DIR" "$profile"
}

[[ -f "$SCRIPT_DIR/arest" ]] || {
  printf 'install: arest executable not found next to install.sh\n' >&2
  exit 1
}

new_version=$(version_from "$SCRIPT_DIR/src/lib/core.sh")
old_version=$(version_from "$BUNDLE_DIR/src/lib/core.sh")
was_installed=false
[[ -f $BUNDLE_DIR/arest ]] && was_installed=true

print_header
printf '  Terminal: %s\n' "$TERMINAL_NAME"
printf '  Shell:    %s\n\n' "$LOGIN_SHELL"

mkdir -p "$INSTALL_DIR"
mkdir -p "$BUNDLE_DIR"
install -m 755 "$SCRIPT_DIR/arest" "$BUNDLE_DIR/arest"
mkdir -p "$BUNDLE_DIR/src"
cp -R "$SCRIPT_DIR/src/lib" "$BUNDLE_DIR/src"
printf '#!/usr/bin/env bash\nexec "%s/arest" "$@"\n' "$BUNDLE_DIR" > "$INSTALL_DIR/arest"
chmod 755 "$INSTALL_DIR/arest"

if [[ $was_installed == true ]]; then
  printf '%s  Replaced: %s → %s%s\n' "$GREEN" "${old_version:-unknown}" "${new_version:-unknown}" "$RESET"
else
  printf '%s  Installed: %s%s\n' "$GREEN" "${new_version:-unknown}" "$RESET"
fi
printf '  Command:  %s/arest\n' "$INSTALL_DIR"
printf '  Bundle:   %s\n' "$BUNDLE_DIR"
configure_path
printf '\n%sRestart your terminal or run:%s exec "%s" -l\n' "$CYAN" "$RESET" "${SHELL:-/bin/zsh}"
