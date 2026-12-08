register() {
  api_request POST /register "{\"developerID\":\"$(json_escape "$1")\",\"email\":\"$(json_escape "$2")\"}"
  printf '\nDeveloper ID registered successfully.\n'
}

pretty_json() {
  printf '%s' "$1" | python3 -m json.tool
}

get_adp() {
  local response url answer
  require_valid_adp_id "$1"
  response=$(api_request GET "/adps/$1")
  record_adp_id "$1"
  pretty_json "$response"
  url=$(printf '%s' "$response" | sed -nE 's/.*"downloadURL"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p')
  url=${url//\\\//\/}
  if [[ -n $url ]]; then
    printf 'Download URL: %s\n' "$url"
    read -r -p 'Open in browser? [Y/n] ' answer || true
    [[ -z $answer || $answer == [Yy] ]] && open "$url"
  fi
  printf '\nADP status checked successfully.\n'
}

process_adp() {
  require_valid_adp_id "$1"
  api_request POST /adps "{\"adpID\":\"$(json_escape "$1")\"}"
  record_adp_id "$1"
  printf '\nADP processing request submitted successfully.\n'
}

federate() {
  api_request POST /federate "{\"source\":\"$(json_escape "$1")\"}"
  printf '\nSource federated successfully.\n'
}

update() {
  install_latest_version "${1:-}"
}

usage() { printf 'Usage: arest [command]\n\nCommands: register, get-adp, process-adp, federate, update, version\n'; }

interactive_menu() {
  local selected=0 id email source
  while true; do
    choose_menu_option "$selected" || return
    selected=$((MENU_CHOICE - 1))
    case $MENU_CHOICE in
      1) select_adp_id && get_adp "$SELECTED_ADP_ID" && return_to_menu ;;
      2) select_adp_id && process_adp "$SELECTED_ADP_ID" && return_to_menu ;;
      3) id=$(prompt 'Apple Developer ID') && email=$(prompt 'Email address') && register "$id" "$email" && return_to_menu ;;
      4) source=$(prompt 'Source URL') && federate "$source" && return_to_menu ;;
      5) update; return_to_menu ;;
      6) display_adp_history; return_to_menu ;;
      7) settings_menu ;;
      8) return ;;
    esac
  done
}
