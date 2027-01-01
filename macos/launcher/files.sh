#!/usr/bin/env bash
# Aba Arquivos do launcher, no lugar do rofi-file-browser-extended. Fala o mesmo protocolo dos scripts do rofi.
#   ROFI_RETV 0 lista | 1 linha escolhida | 2 texto digitado (>comando) | 12 abrir com | 13 ocultos | 14 pasta acima | 15 inicio
set -u
CWD="$RUN/cwd"; HIDDEN="$RUN/hidden"
dir="$(cat "$CWD" 2>/dev/null)"; [ -d "$dir" ] || dir="$HOME"
msg() { printf '\0message\x1f%s\n' "$1"; }
row() { printf '%s\0info\x1f%s\n' "$1" "$2"; }

list() {
  printf '%s' "$dir" > "$CWD"
  msg "${1:-${dir/#$HOME/~}}"
  [ "$dir" = / ] || row $'\xef\x84\x95  ..' "file:$(dirname "$dir")"
  if ! ls "$dir" >/dev/null 2>&1; then row "sem permissão para ler esta pasta (Ajustes > Privacidade > Arquivos e Pastas)" ""; return; fi
  shopt -s nullglob; [ -e "$HIDDEN" ] && shopt -s dotglob
  local e files=()
  for e in "${dir%/}"/*; do
    if [ -d "$e" ] && [[ "$e" != *.app ]]; then row $'\xef\x81\xbb  '"${e##*/}/" "file:$e"; else files+=("$e"); fi
  done
  for e in ${files[@]+"${files[@]}"}; do row $'\xef\x85\x9b  '"${e##*/}" "file:$e"; done
}
app() { [ -d "/Applications/$1.app" ] || [ -d "/System/Applications/$1.app" ]; }

info="${ROFI_INFO:-}"; path="${info#*:}"
case "${ROFI_RETV:-0}" in
  0)  list ;;
  13) if [ -e "$HIDDEN" ]; then rm "$HIDDEN"; else : > "$HIDDEN"; fi; list ;;
  14) dir="$(dirname "$dir")"; list ;;
  15) dir="$HOME"; list ;;
  12) case "$info" in file:*) ;; *) list; exit ;; esac
      msg "abrir com: ${path##*/}"
      row "Neovim" "nvim:$path"
      for a in "Visual Studio Code" Zed Preview "QuickTime Player"; do app "$a" && row "$a" "app $a:$path"; done
      row "Yazi" "yazi:$path"
      row "Mostrar no Finder" "reveal:$path"
      row "Copiar o caminho" "copy:$path" ;;
  1)  case "$info" in
        file:*) if [ -d "$path" ] && [[ "$path" != *.app ]]; then dir="$path"; list; else setsid -f open "$path"; fi ;;
        nvim:*) setsid -f ghostty -e nvim "$path" ;;
        yazi:*) setsid -f ghostty -e yazi "$path" ;;
        app\ *) a="${info%%:*}"; setsid -f open -a "${a#app }" "$path" ;;
        reveal:*) setsid -f open -R "$path" ;;
        copy:*) printf '%s' "$path" | wl-copy ;;
        *) list ;;
      esac ;;
  2)  case "$1" in
        *\>*) m="$("$SCRIPTS/rofi-cmds.sh" --run "${1#*>}")" || list "$m" ;;
        *)    list "nada com esse nome aqui · para rodar um comando, comece com >" ;;
      esac ;;
esac
