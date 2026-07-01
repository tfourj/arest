#!/usr/bin/env bash

set -euo pipefail

script_source=${BASH_SOURCE[0]:-}
if [[ -n $script_source && -e $script_source ]]; then
  SCRIPT_DIR="$(cd "$(dirname "$script_source")" && pwd)"
else
  SCRIPT_DIR=""
fi
readonly SCRIPT_DIR
readonly INSTALL_DIR="${1:-$HOME/.local/bin}"
readonly BUNDLE_DIR="$HOME/.local/share/arest"
readonly SOURCE_URL_BASE="${AREST_INSTALL_SOURCE_URL:-https://raw.githubusercontent.com/tfourj/arest/main}"
readonly TERMINAL_NAME="${TERM_PROGRAM:-${TERM:-Unknown terminal}}"
login_shell_path=${SHELL:-/bin/sh}
readonly LOGIN_SHELL="${login_shell_path##*/}"
SOURCE_DIR="$SCRIPT_DIR"
SOURCE_LABEL="local checkout"
TEMP_SOURCE_DIR=""
SOURCE_FILES=(
  arest
  src/lib/core.sh
  src/lib/api.sh
  src/lib/history.sh
  src/lib/ui.sh
  src/lib/settings.sh
  src/lib/actions.sh
)

fail() {
  printf 'install: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  [[ -n $TEMP_SOURCE_DIR ]] || return 0
  rm -rf "$TEMP_SOURCE_DIR"
}

trap cleanup EXIT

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

cache_busted_url() {
  local url=$1 separator="?"
  case $url in
    http://*|https://*)
      [[ $url == *\?* ]] && separator="&"
      printf '%s%sarest_cache_bust=%s' "$url" "$separator" "$(date +%s)"
      ;;
    *) printf '%s' "$url" ;;
  esac
}

has_local_source() {
  [[ -n $SCRIPT_DIR && -f "$SCRIPT_DIR/install.sh" && -f "$SCRIPT_DIR/arest" && -d "$SCRIPT_DIR/src/lib" ]]
}

download_source_bundle() {
  local file target url url_base
  command -v curl >/dev/null 2>&1 || fail "curl is required to download arest."

  TEMP_SOURCE_DIR=$(mktemp -d) || fail "could not create a temporary directory."
  url_base=${SOURCE_URL_BASE%/}

  for file in "${SOURCE_FILES[@]}"; do
    target="$TEMP_SOURCE_DIR/$file"
    url=$(cache_busted_url "$url_base/$file")
    mkdir -p "$(dirname "$target")"
    curl --fail --location --silent --show-error --header 'Cache-Control: no-cache' \
      --header 'Pragma: no-cache' --output "$target" "$url" || {
      fail "could not download $file from $url_base."
    }
  done

  chmod 755 "$TEMP_SOURCE_DIR/arest"
  SOURCE_DIR="$TEMP_SOURCE_DIR"
  SOURCE_LABEL="$url_base"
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

has_local_source || download_source_bundle

[[ -f "$SOURCE_DIR/arest" && -d "$SOURCE_DIR/src/lib" ]] || fail "arest source files are missing."

new_version=$(version_from "$SOURCE_DIR/src/lib/core.sh")
old_version=$(version_from "$BUNDLE_DIR/src/lib/core.sh")
was_installed=false
escaped_install_dir=${INSTALL_DIR//\\/\\\\}
escaped_install_dir=${escaped_install_dir//\"/\\\"}
[[ -f $BUNDLE_DIR/arest ]] && was_installed=true

print_header
printf '  Source:   %s\n' "$SOURCE_LABEL"
printf '  Terminal: %s\n' "$TERMINAL_NAME"
printf '  Shell:    %s\n\n' "$LOGIN_SHELL"

mkdir -p "$INSTALL_DIR"
mkdir -p "$BUNDLE_DIR"
install -m 755 "$SOURCE_DIR/arest" "$BUNDLE_DIR/arest"
mkdir -p "$BUNDLE_DIR/src"
cp -R "$SOURCE_DIR/src/lib" "$BUNDLE_DIR/src"
printf '%s\n' "$INSTALL_DIR" > "$BUNDLE_DIR/install-dir"
{
  printf '#!/usr/bin/env bash\n'
  printf 'export AREST_INSTALL_DIR="%s"\n' "$escaped_install_dir"
  printf 'exec "%s/arest" "$@"\n' "$BUNDLE_DIR"
} > "$INSTALL_DIR/arest"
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
