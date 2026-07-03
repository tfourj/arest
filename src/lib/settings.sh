save_history_limit() {
  local limit=$1
  [[ $limit =~ ^[1-9][0-9]*$ ]] && [[ $limit -le 50 ]] || error "History limit must be 1 to 50."
  mkdir -p "$CONFIG_DIR"
  printf 'adp_history_limit=%s\n' "$limit" > "$SETTINGS_FILE"
}

settings_menu() {
  local choice limit
  while true; do
    [[ -t 1 ]] && clear
    printf '%sSETTINGS%s\n' "$UI_ACCENT" "$UI_RESET"
    printf '1. Set ADP history limit (current: %s)\n' "$(history_limit)"
    printf '2. Clear saved ADP IDs\n3. Back\n'
    read -r -p 'Choose an option [b to return]: ' choice || return 1
    case $choice in
      1) limit=$(prompt 'History limit (1-50)') || continue; save_history_limit "$limit" ;;
      2) rm -f "$ADP_HISTORY_FILE"; printf 'Saved ADP IDs cleared.\n' ;;
      3|b|B) return 0 ;;
    esac
  done
}
