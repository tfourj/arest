readonly API_BASE_URL="https://api.altstore.io"
readonly AREST_VERSION="0.12.0"
readonly CONFIG_DIR="$HOME/.config/arest"
readonly UPDATE_CONFIG_FILE="$CONFIG_DIR/update-url"
readonly SETTINGS_FILE="$CONFIG_DIR/settings"
readonly ADP_HISTORY_FILE="$CONFIG_DIR/adp-history"
default_update_source=${AREST_UPDATE_SOURCE_URL:-}
if [[ -z $default_update_source ]]; then
  default_update_source=${AREST_INSTALL_SOURCE_URL:-https://raw.githubusercontent.com/tfourj/arest/main}
fi
readonly DEFAULT_UPDATE_SOURCE_URL="$default_update_source"

error() {
  printf 'arest: %s\n' "$*" >&2
  exit 1
}

require_python3() {
  command -v python3 >/dev/null 2>&1 || error 'Python 3 is required. Install it with: brew install python'
}

normalize_update_source() {
  local source=${1:-}
  [[ -n $source ]] || source=$DEFAULT_UPDATE_SOURCE_URL
  source=${source%%\?*}
  source=${source%/}
  case $source in
    */install.sh) source=${source%/install.sh} ;;
    */src/lib/core.sh) source=${source%/src/lib/core.sh} ;;
    https://raw.githubusercontent.com/*/arest) source=${source%/arest} ;;
  esac
  printf '%s' "$source"
}

configured_update_source() {
  local source=${1:-}
  [[ -z $source && -f $UPDATE_CONFIG_FILE ]] && source=$(<"$UPDATE_CONFIG_FILE")
  normalize_update_source "$source"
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

semver_gt() {
  local newer=$1 current=$2
  local newer_major newer_minor newer_patch current_major current_minor current_patch
  [[ $newer =~ ^[0-9]+[.][0-9]+[.][0-9]+$ ]] || return 1
  [[ $current =~ ^[0-9]+[.][0-9]+[.][0-9]+$ ]] || return 1

  IFS=. read -r newer_major newer_minor newer_patch <<< "$newer"
  IFS=. read -r current_major current_minor current_patch <<< "$current"

  (( 10#$newer_major > 10#$current_major )) && return 0
  (( 10#$newer_major < 10#$current_major )) && return 1
  (( 10#$newer_minor > 10#$current_minor )) && return 0
  (( 10#$newer_minor < 10#$current_minor )) && return 1
  (( 10#$newer_patch > 10#$current_patch ))
}

latest_remote_version() {
  local source=${1:-} core core_url version
  source=$(normalize_update_source "$source")
  core_url=$(cache_busted_url "$source/src/lib/core.sh")
  core=$(curl --fail --location --silent --show-error \
    --header 'Cache-Control: no-cache' --header 'Pragma: no-cache' "$core_url") || return 1
  version=$(printf '%s' "$core" | sed -nE 's/^readonly AREST_VERSION="([0-9]+\.[0-9]+\.[0-9]+)"$/\1/p' | head -n 1)
  [[ -n $version ]] || return 1
  printf '%s' "$version"
}

installed_command_dir() {
  local command_path install_dir
  if [[ -n ${AREST_INSTALL_DIR:-} ]]; then
    printf '%s' "$AREST_INSTALL_DIR"
    return
  fi

  if [[ -f "$APP_DIR/install-dir" ]]; then
    install_dir=$(sed -n '1p' "$APP_DIR/install-dir")
    [[ -n $install_dir ]] && { printf '%s' "$install_dir"; return; }
  fi

  command_path=$(command -v arest 2>/dev/null || true)
  if [[ -n $command_path && $command_path == /* ]]; then
    dirname "$command_path"
    return
  fi

  printf '%s/.local/bin' "$HOME"
}

run_update_installer() {
  local source=${1:-} install_dir temp installer installer_url status
  source=$(normalize_update_source "$source")
  install_dir=$(installed_command_dir)
  temp=$(mktemp -d) || return 1
  installer="$temp/install.sh"
  installer_url=$(cache_busted_url "$source/install.sh")

  curl --fail --location --silent --show-error --header 'Cache-Control: no-cache' \
    --header 'Pragma: no-cache' --output "$installer" "$installer_url" || {
    rm -rf "$temp"
    return 1
  }

  AREST_INSTALL_SOURCE_URL="$source" AREST_SKIP_UPDATE_CHECK=1 bash "$installer" "$install_dir" || {
    status=$?
    rm -rf "$temp"
    return "$status"
  }

  rm -rf "$temp"
}

install_latest_version() {
  local source=${1:-} remote_version
  source=$(configured_update_source "$source")
  remote_version=$(latest_remote_version "$source") || error "Could not check the latest arest version."

  if ! semver_gt "$remote_version" "$AREST_VERSION"; then
    printf 'arest %s is already up to date.\n' "$AREST_VERSION"
    return
  fi

  printf 'Updating arest from %s to %s...\n' "$AREST_VERSION" "$remote_version"
  run_update_installer "$source" || error "Could not install arest $remote_version."
  mkdir -p "$CONFIG_DIR"
  printf '%s\n' "$source" > "$UPDATE_CONFIG_FILE"
}

confirm_auto_update() {
  local remote_version=$1 answer
  printf 'arest %s is available. Update from %s now? [Y/n] ' "$remote_version" "$AREST_VERSION" >&2
  IFS= read -r answer || return 1
  [[ -z $answer || $answer == [Yy] ]]
}

auto_update_if_needed() {
  local source remote_version
  [[ ${AREST_SKIP_UPDATE_CHECK:-} == 1 ]] && return 0
  case ${1:-} in
    update|version|--version|-v) return 0 ;;
  esac
  command -v curl >/dev/null 2>&1 || return 0

  source=$(configured_update_source)
  remote_version=$(latest_remote_version "$source" 2>/dev/null) || return 0
  semver_gt "$remote_version" "$AREST_VERSION" || return 0
  [[ -t 0 ]] || return 0

  if ! confirm_auto_update "$remote_version"; then
    printf 'Skipping arest update.\n' >&2
    return 0
  fi

  printf 'Updating arest from %s to %s...\n' "$AREST_VERSION" "$remote_version" >&2
  if run_update_installer "$source" >&2; then
    printf 'Restarting arest %s...\n' "$remote_version" >&2
    AREST_SKIP_UPDATE_CHECK=1 exec "$APP_DIR/arest" "$@"
  fi
  printf 'arest: update failed; continuing with %s.\n' "$AREST_VERSION" >&2
}

json_escape() {
  local value=$1
  value=${value//\\/\\\\}
  value=${value//\"/\\\"}
  value=${value//$'\n'/\\n}
  printf '%s' "$value"
}

prompt() {
  local label=$1 value
  read -r -p "$label [b to return]: " value || return 1
  [[ $value == b ]] && return 2
  [[ -n $value ]] || return 1
  printf '%s' "$value"
}

current_executable() {
  printf '%s' "$APP_DIR/arest"
}
