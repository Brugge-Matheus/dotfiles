#!/usr/bin/env bash
# Aba Apps do launcher (no rofi era o modo drun). Mesmo protocolo dos scripts do rofi. Os mais usados vem primeiro.
set -u
C="${XDG_CACHE_HOME:-$HOME/.cache}/launcher-apps"; mkdir -p "$C"; touch "$C/usos"
row() { printf '%s\0info\x1f%s\n' "$1" "$2"; }

list() {
  printf '\0markup-rows\x1ftrue\n'; printf '\0message\x1f%s\n' "${1:-}"
  shopt -s nullglob
  local apps=(/Applications/*.app /Applications/*/*.app /System/Applications/*.app /System/Applications/Utilities/*.app
              "$HOME"/Applications/*.app /System/Library/CoreServices/Finder.app)
  # nome traduzido (ex.: Calculator -> Calculadora): vem do Spotlight, guardado enquanto a lista de apps for a mesma
  if [ "$(printf '%s\n' "${apps[@]}")" != "$(cat "$C/lista" 2>/dev/null)" ]; then
    mdls -raw -nullMarker '' -name kMDItemDisplayName "${apps[@]}" 2>/dev/null | tr '\000' '\n' > "$C/nomes"; echo >> "$C/nomes"
    printf '%s\n' "${apps[@]}" > "$C/lista"
  fi
  paste -d '\t' "$C/lista" "$C/nomes" | gawk -F '\t' -v usos="$C/usos" '
    function esc(s) { gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); return s }
    BEGIN { while ((getline l < usos) > 0) n[l]++ }
    {
      file = $1; sub(/.*\//, "", file); sub(/\.app$/, "", file); name = $2; sub(/\.app$/, "", name); if (name == "") name = file
      extra = (tolower(name) != tolower(file)) ? "  <span foreground=\"#55555a\">" esc(file) "</span>" : ""
      printf "%06d\t%s\t%s%s\t%s\n", 999999 - n[$1], tolower(name), esc(name), extra, $1
    }' | sort | while IFS=$'\t' read -r _ _ label path; do row "$label" "app:$path"; done
}

info="${ROFI_INFO:-}"
case "${ROFI_RETV:-0}" in
  1) case "$info" in
       app:*) { tail -n 300 "$C/usos"; echo "${info#app:}"; } > "$C/usos.tmp" && mv "$C/usos.tmp" "$C/usos"
              app="${info#app:}"; new="$HOME/Applications/Ghostty Nova Janela.app"   # "open" so ativaria a janela que ja existe
              if [ "$app" = /Applications/Ghostty.app ] && [ -d "$new" ]; then app="$new"; fi
              setsid -f open "$app" ;;
       *) list ;;
     esac ;;
  2) case "$1" in
       *\>*) m="$("$SCRIPTS/rofi-cmds.sh" --run "${1#*>}")" || list "$m" ;;
       *)    list "nenhum app com esse nome · para rodar um comando, comece com >" ;;
     esac ;;
  *) list ;;
esac
