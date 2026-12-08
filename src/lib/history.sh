readonly ADP_ID_FORMAT='[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}'
readonly ADP_ID_EXAMPLE='xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx'

is_valid_adp_id() {
  [[ $1 =~ ^${ADP_ID_FORMAT}$ ]]
}

require_valid_adp_id() {
  is_valid_adp_id "$1" || error "Invalid ADP ID '$1'. Expected format: $ADP_ID_EXAMPLE"
}

history_limit() {
  local limit=""
  [[ -f $SETTINGS_FILE ]] && limit=$(sed -nE 's/^adp_history_limit=([0-9]+)$/\1/p' "$SETTINGS_FILE" | head -n 1)
  [[ $limit =~ ^[1-9][0-9]*$ ]] && [[ $limit -le 50 ]] && printf '%s' "$limit" || printf '5'
}

valid_adp_history() {
  [[ -f $ADP_HISTORY_FILE ]] || return 0
  grep -E "^${ADP_ID_FORMAT}("$'\t'"|$)" "$ADP_HISTORY_FILE" || true
}

record_adp_id() {
  local id=$1 limit saved_at temp trimmed
  mkdir -p "$CONFIG_DIR"
  limit=$(history_limit)
  saved_at=$(date '+%H:%M %d.%m.%Y')
  temp=$(mktemp "$CONFIG_DIR/adp-history.XXXXXX") || error "Could not save ADP history."
  {
    printf '%s\t%s\n' "$id" "$saved_at"
    valid_adp_history | awk -F '\t' -v id="$id" '$1 != id'
  } > "$temp"
  trimmed=$(mktemp "$CONFIG_DIR/adp-history.trimmed.XXXXXX")
  head -n "$limit" "$temp" > "$trimmed"
  rm -f "$temp"
  mv "$trimmed" "$ADP_HISTORY_FILE"
}

display_adp_history() {
  local history
  history=$(valid_adp_history)
  [[ -n $history ]] || { printf 'No ADP IDs have been checked yet.\n'; return; }
  printf '%s%sRecently checked ADP IDs%s\n' "$UI_ACCENT" "$UI_BOLD" "$UI_RESET"
  printf '%s\n' "$history" | awk -F '\t' '{ printf "%d. %s%s\n", NR, $1, ($2 == "" ? "" : " [" $2 "]") }'
}

select_adp_id() {
  local choice saved_entry history
  history=$(valid_adp_history)
  if [[ -n $history ]]; then
    display_adp_history
    read -r -p 'Select saved ID by number, or enter a new ADP ID [b to return]: ' choice || return 1
    [[ $choice == b ]] && return 2
    if [[ $choice =~ ^[1-9][0-9]*$ ]]; then
      saved_entry=$(sed -n "${choice}p" <<< "$history")
      SELECTED_ADP_ID=${saved_entry%%$'\t'*}
      [[ -n $SELECTED_ADP_ID ]] || error "No saved ADP ID exists at position $choice."
    else
      SELECTED_ADP_ID=$choice
    fi
  else
    SELECTED_ADP_ID=$(prompt 'Notarized ADP ID') || return
  fi
}
