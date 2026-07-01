if [[ -t 1 ]]; then
  UI_RESET=$(tput sgr0); UI_BOLD=$(tput bold); UI_BORDER=$(tput setaf 4)
  UI_ACCENT=$(tput setaf 6); UI_SUCCESS=$(tput setaf 2)
  UI_SELECTED_BACKGROUND=$(tput setab 4); UI_SELECTED_TEXT=$(tput setaf 7)
else
  UI_RESET=""; UI_BOLD=""; UI_BORDER=""; UI_ACCENT=""; UI_SUCCESS=""
  UI_SELECTED_BACKGROUND=""; UI_SELECTED_TEXT=""
fi

render_menu_item() {
  local index=$1 selected=$2 label=$3
  local number=$((index + 1))
  if [[ $index -eq $selected ]]; then
    printf '%s%s  › %d. %-32s%s\n' \
      "$UI_SELECTED_BACKGROUND" "$UI_SELECTED_TEXT" "$number" "$label" "$UI_RESET"
  else
    printf '    %d. %-32s\n' "$number" "$label"
  fi
}

render_menu() {
  local selected=$1
  [[ -t 1 ]] && clear
  printf '%s╭──────────────────────────────────────────╮\n' "$UI_BORDER"
  printf '│%s%s                  A R E S T               %s%s│\n' "$UI_ACCENT" "$UI_BOLD" "$UI_RESET" "$UI_BORDER"
  printf '│             AltStore API helper          │\n'
  printf '│              version %-5s               │\n' "$AREST_VERSION"
  printf '╰──────────────────────────────────────────╯%s\n\n' "$UI_RESET"
  render_menu_item 0 "$selected" 'Register Developer ID'
  render_menu_item 1 "$selected" 'Check or download ADP'
  render_menu_item 2 "$selected" 'Process ADP'
  render_menu_item 3 "$selected" 'Federate source'
  render_menu_item 4 "$selected" 'Update arest'
  render_menu_item 5 "$selected" 'ADP history'
  render_menu_item 6 "$selected" 'Settings'
  render_menu_item 7 "$selected" 'Exit'
  printf '\n%s↑/↓%s navigate  %s1-8%s select  %sEnter%s select  %sb%s back  %sq%s quit\n' \
    "$UI_ACCENT" "$UI_RESET" "$UI_ACCENT" "$UI_RESET" "$UI_ACCENT" "$UI_RESET" \
    "$UI_ACCENT" "$UI_RESET" "$UI_ACCENT" "$UI_RESET"
}

choose_menu_option() {
  local selected=$1 key sequence
  while true; do
    render_menu "$selected"
    IFS= read -rsn1 key || return 1
    case $key in
      $'\e') IFS= read -rsn2 sequence || continue; case $sequence in '[A') selected=$(( (selected + 7) % 8 )) ;; '[B') selected=$(( (selected + 1) % 8 )) ;; esac ;;
      '') MENU_CHOICE=$((selected + 1)); return ;;
      [1-8]) MENU_CHOICE=$key; return ;;
      q|Q) MENU_CHOICE=8; return ;;
    esac
  done
}

return_to_menu() {
  printf '%s%s✓ Complete%s\n' "$UI_SUCCESS" "$UI_BOLD" "$UI_RESET"
  read -r -p 'Press Return to return to the menu...'
}
