history_limit() {
  local limit=""
  [[ -f $SETTINGS_FILE ]] && limit=$(sed -nE 's/^adp_history_limit=([0-9]+)$/\1/p' "$SETTINGS_FILE" | head -n 1)
  [[ $limit =~ ^[1-9][0-9]*$ ]] && [[ $limit -le 50 ]] && printf '%s' "$limit" || printf '5'
}

record_adp_id() {
  local id=$1 limit temp trimmed
  mkdir -p "$CONFIG_DIR"
  limit=$(history_limit)
  temp=$(mktemp "$CONFIG_DIR/adp-history.XXXXXX") || error "Could not save ADP history."
  {
    printf '%s\n' "$id"
    [[ -f $ADP_HISTORY_FILE ]] && awk -v id="$id" '$0 != id' "$ADP_HISTORY_FILE"
  } > "$temp"
  trimmed=$(mktemp "$CONFIG_DIR/adp-history.trimmed.XXXXXX")
  head -n "$limit" "$temp" > "$trimmed"
  rm -f "$temp"
  mv "$trimmed" "$ADP_HISTORY_FILE"
}

display_adp_history() {
  [[ -s $ADP_HISTORY_FILE ]] || { printf 'No ADP IDs have been checked yet.\n'; return; }
  printf '%s%sRecently checked ADP IDs%s\n' "$UI_ACCENT" "$UI_BOLD" "$UI_RESET"
  nl -ba "$ADP_HISTORY_FILE"
}

select_adp_id() {
  local choice
  if [[ -s $ADP_HISTORY_FILE ]]; then
    display_adp_history
    read -r -p 'Select saved ID by number, or enter a new ADP ID [b to return]: ' choice || return 1
    [[ $choice == b ]] && return 2
    if [[ $choice =~ ^[1-9][0-9]*$ ]]; then
      SELECTED_ADP_ID=$(sed -n "${choice}p" "$ADP_HISTORY_FILE")
      [[ -n $SELECTED_ADP_ID ]] || error "No saved ADP ID exists at position $choice."
    else
      SELECTED_ADP_ID=$choice
    fi
  else
    SELECTED_ADP_ID=$(prompt 'Notarized ADP ID') || return
  fi
}
