#!/usr/bin/env bash
# openwith.sh — "Abrir com…": escolhe QUALQUER app instalado (rofi) e abre o arquivo selecionado nele (tecla W).
# Lista os .desktop (Name) e roda pelo gtk-launch, igual ao "abrir com" do Thunar.
set -u
f="${1:-}"; [ -n "$f" ] || exit 1
if [ "$(uname -s)" = "Darwin" ]; then   # macOS: lista os .app no fzf e abre com `open -a`
  app="$(find /Applications /System/Applications ~/Applications -maxdepth 2 -name '*.app' -prune 2>/dev/null | sort -f |
    fzf --height=60% --reverse --delimiter=/ --with-nth=-1 --prompt="abrir com> " --header="$(basename -- "$f")")" || exit 0
  exec open -a "$app" "$f"
fi
declare -A id
list="$(for d in /usr/share/applications ~/.local/share/applications /var/lib/flatpak/exports/share/applications; do
  [ -d "$d" ] || continue
  for a in "$d"/*.desktop; do
    grep -qE '^(NoDisplay|Hidden)=true' "$a" && continue
    n="$(grep -m1 '^Name=' "$a" | cut -d= -f2-)"; [ -n "$n" ] && printf '%s\t%s\n' "$n" "$(basename "$a" .desktop)"
  done
done | sort -fu)"
pick="$(printf '%s\n' "$list" | cut -f1 | rofi -dmenu -i -p "abrir com" -mesg "$(basename -- "$f")")" || exit 0
app="$(printf '%s\n' "$list" | awk -F'\t' -v p="$pick" '$1==p{print $2; exit}')"
[ -n "$app" ] && setsid -f gtk-launch "$app" "$f" >/dev/null 2>&1
