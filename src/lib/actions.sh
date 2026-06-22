register() {
  api_request POST /register "{\"developerID\":\"$(json_escape "$1")\",\"email\":\"$(json_escape "$2")\"}"
  printf '\nDeveloper ID registered successfully.\n'
}

pretty_json() {
  local json=${1//\\\//\/} char indent=0 index in_string=false escaped=false
  for ((index = 0; index < ${#json}; index++)); do
    char=${json:index:1}
    if [[ $in_string == true ]]; then
      printf '%s' "$char"
      if [[ $escaped == true ]]; then
        escaped=false
      elif [[ $char == \\ ]]; then
        escaped=true
      elif [[ $char == '"' ]]; then
        in_string=false
      fi
      continue
    fi

    case $char in
      '"') in_string=true; printf '%s' "$char" ;;
      '{'|'[') printf '%s\n' "$char"; ((indent += 2)); printf '%*s' "$indent" '' ;;
      '}'|']') printf '\n'; ((indent -= 2)); printf '%*s%s' "$indent" '' "$char" ;;
      ',') printf ',\n%*s' "$indent" '' ;;
      ':') printf ': ' ;;
      [[:space:]]) ;;
      *) printf '%s' "$char" ;;
    esac
  done
  printf '\n'
}

get_adp() {
  local response url answer
  response=$(api_request GET "/adps/$1")
  record_adp_id "$1"
  pretty_json "$response"
  url=$(printf '%s' "$response" | sed -nE 's/.*"downloadURL"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p')
  url=${url//\\\//\/}
  if [[ -n $url ]]; then
    printf 'Download URL: %s\n' "$url"
    read -r -p 'Open in browser? [y/N/b] ' answer || true
    [[ $answer == [Yy] ]] && open "$url"
  fi
  printf '\nADP status checked successfully.\n'
}

process_adp() {
  api_request POST /adps "{\"adpID\":\"$(json_escape "$1")\"}"
  record_adp_id "$1"
  printf '\nADP processing request submitted successfully.\n'
}

federate() {
  api_request POST /federate "{\"source\":\"$(json_escape "$1")\"}"
  printf '\nSource federated successfully.\n'
}

update() {
  local url=${1-} base temp version file
  local files=(arest src/lib/core.sh src/lib/api.sh src/lib/history.sh src/lib/ui.sh src/lib/settings.sh src/lib/actions.sh)
  [[ -z $url && -f $UPDATE_CONFIG_FILE ]] && url=$(<"$UPDATE_CONFIG_FILE")
  [[ -n $url && $url =~ ^https://.*/arest$ ]] || error "Run: arest update <https-url-to-src/arest>"
  base=${url%/arest}
  temp=$(mktemp -d "$APP_DIR.update.XXXXXX") || error "Could not create update workspace."
  for file in "${files[@]}"; do
    mkdir -p "$temp/$(dirname "$file")"
    curl --fail --location --silent --show-error --output "$temp/$file" "$base/$file" || { rm -rf "$temp"; error "Could not download the update."; }
  done
  version=$(sed -nE 's/^readonly AREST_VERSION="([0-9]+\.[0-9]+\.[0-9]+)"$/\1/p' "$temp/src/lib/core.sh")
  [[ -n $version ]] || { rm -rf "$temp"; error "Downloaded files are not a valid arest release."; }
  mkdir -p "$CONFIG_DIR"
  printf '%s\n' "$url" > "$UPDATE_CONFIG_FILE"
  if [[ $version == "$AREST_VERSION" ]]; then rm -rf "$temp"; printf 'arest %s is already up to date.\n' "$AREST_VERSION"; return; fi
  cp -R "$temp/." "$APP_DIR"; chmod 755 "$APP_DIR/arest"; rm -rf "$temp"
  printf 'Updated arest from %s to %s.\n' "$AREST_VERSION" "$version"
}

usage() { printf 'Usage: arest [command]\n\nCommands: register, get-adp, process-adp, federate, update, version\n'; }

interactive_menu() {
  local selected=0 id email source
  while true; do
    choose_menu_option "$selected" || return
    selected=$((MENU_CHOICE - 1))
    case $MENU_CHOICE in
      1) id=$(prompt 'Apple Developer ID') && email=$(prompt 'Email address') && register "$id" "$email" && return_to_menu ;;
      2) select_adp_id && get_adp "$SELECTED_ADP_ID" && return_to_menu ;;
      3) select_adp_id && process_adp "$SELECTED_ADP_ID" && return_to_menu ;;
      4) source=$(prompt 'Source URL') && federate "$source" && return_to_menu ;;
      5) update ;;
      6) display_adp_history; return_to_menu ;;
      7) settings_menu ;;
      8) return ;;
    esac
  done
}
