#!/usr/bin/env bash
# compress.sh — compacta no yazi (tecla C). Uso: compress.sh ARQ...  (%s do yazi: selecionados, ou o item sob o cursor)
# Sem selecao usa o item sob o cursor. Formato: lista no rofi (como "abrir com"). Nome: digite so o nome
# (a extensao e adicionada) ou um caminho completo, ex: ~/teste/arquivo-zip.
# Sem rofi (macOS) as perguntas sao feitas no proprio terminal, com fzf.
set -u
GUI=; command -v rofi >/dev/null && GUI=1
[ -z "$GUI" ] || exec 2>>/tmp/yazi-compress.log   # no terminal o stderr fica na tela (e onde o fzf desenha)

# menu PROMPT MENSAGEM: escolhe uma linha do stdin
menu() { if [ -n "$GUI" ]; then rofi -dmenu -i -p "$1" -mesg "$2"; else fzf --height=40% --reverse --prompt="$1> " --header="$2"; fi; }
msg()  { if [ -n "$GUI" ]; then notify-send "Compactar" "$1"; else echo "$1"; sleep 0.8; fi; }
[ -n "${1:-}" ] || { msg "nada para compactar"; exit 1; }

fmt="$(printf '%s\n' zip tar.gz tar.zst tar.xz tar.bz2 tar 7z gz |
  menu "compactar em" "$# item(ns): $(basename -- "$1")$([ $# -gt 1 ] && echo ' …')")" || exit 0
[ -n "$fmt" ] || exit 0

if [ $# -eq 1 ]; then base="$(basename -- "$1")"; [ -d "$1" ] || base="${base%.*}"; else base="$(basename -- "$PWD")"; fi
if [ -n "$GUI" ]; then
  name="$(rofi -dmenu -p "nome ($fmt)" -mesg "só o nome, ou caminho completo (ex: ~/teste/arquivo)" -filter "$base" </dev/null)" || exit 0
  [ -n "$name" ] || exit 0
else
  read -rp "nome ou caminho completo, sem .$fmt [$base]: " name || exit 0
  name="${name:-$base}"
fi
name="${name/#\~/$HOME}"; name="${name%".$fmt"}"
out="$name.$fmt"
case "$out" in /*) ;; *) out="$PWD/$out" ;; esac
mkdir -p -- "$(dirname -- "$out")"
if [ -e "$out" ]; then
  [ "$(printf 'não\nsim\n' | menu "sobrescrever?" "$(basename "$out") já existe")" = sim ] || exit 0
  rm -rf -- "$out"
fi

args=(); for f in "$@"; do args+=("$(realpath --relative-to="$PWD" -- "$f")"); done
case "$fmt" in
  zip)     zip -rq "$out" "${args[@]}" ;;
  tar)     tar -cf "$out" "${args[@]}" ;;
  tar.gz)  tar -czf "$out" "${args[@]}" ;;
  tar.zst) tar --zstd -cf "$out" "${args[@]}" ;;
  tar.xz)  tar -cJf "$out" "${args[@]}" ;;
  tar.bz2) tar -cjf "$out" "${args[@]}" ;;
  7z)      7z a -bso0 -bsp0 "$out" "${args[@]}" ;;
  gz)      [ $# -eq 1 ] && [ -f "$1" ] && gzip -c -- "$1" >"$out" || { echo "gz so compacta 1 arquivo (use tar.gz)"; false; } ;;
esac && msg "✓ criado: $out" || {
  if [ -n "$GUI" ]; then msg "✗ falhou (veja /tmp/yazi-compress.log)"; else read -rn1 -p "✗ falhou [tecla fecha] "; fi; exit 1; }
