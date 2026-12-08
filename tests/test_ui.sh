t_ui_mode() { ENCY_YES=1; eq "$(ui_mode)" auto; ENCY_YES=0; eq "$(ui_mode </dev/null)" plain; }
t_ui_auto_takes_defaults() { ENCY_YES=1
  ui_msg hello 2>/dev/null; ui_yesno q y; fails ui_yesno q n; eq "$(ui_input p def)" def
  eq "$(ui_menu p b a A b B)" b; eq "$(ui_checklist p x X on y Y off z Z on)" "x z"; eq "$(ui_checklist p x X off)" ""; }
t_ui_plain_prompts() { ENCY_PLAIN=1
  eq "$(echo n | ui_yesno q y && echo y || echo n)" n; eq "$(echo | ui_yesno q y && echo y || echo n)" y
  eq "$(echo typed | ui_input p def 2>/dev/null)" typed; eq "$(echo | ui_input p def 2>/dev/null)" def
  eq "$(echo a | ui_menu p b a A b B 2>/dev/null)" a; eq "$(printf 'y\nn\n\n' | ui_checklist p x X off y Y on z Z on 2>/dev/null)" "x z"
  eq "$(ui_input p def </dev/null 2>/dev/null)" def; }
t_ui_whiptail_path() { stub whiptail 'echo "$@" >"$TMP/w"; echo chosen >&2; exit 0'
  ui_mode() { echo whiptail; }; eq "$(ui_menu p a a A 2>/dev/null)" chosen; has "$(cat "$TMP/w")" --menu; ui_yesno q y; ui_msg m; eq "$(ui_input p d 2>/dev/null)" chosen
  stub whiptail 'printf "x\ny\n" >&2'; eq "$(ui_checklist p x X on y Y on 2>/dev/null)" "x y "; }
