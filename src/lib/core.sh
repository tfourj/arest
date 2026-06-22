readonly API_BASE_URL="https://api.altstore.io"
readonly AREST_VERSION="0.8.0"
readonly CONFIG_DIR="$HOME/.config/arest"
readonly UPDATE_CONFIG_FILE="$CONFIG_DIR/update-url"
readonly SETTINGS_FILE="$CONFIG_DIR/settings"
readonly ADP_HISTORY_FILE="$CONFIG_DIR/adp-history"

error() {
  printf 'arest: %s\n' "$*" >&2
  exit 1
}

require_python3() {
  command -v python3 >/dev/null 2>&1 || error 'Python 3 is required. Install it with: brew install python'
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
