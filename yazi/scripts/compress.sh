#!/usr/bin/env bash
# compress.sh — compacta no yazi (tecla C). Uso: compress.sh ARQ...  (%s do yazi: selecionados, ou o item sob o cursor)
# Sem selecao usa o item sob o cursor. Formato: lista no rofi (como "abrir com"). Nome: digite so o nome
# (a extensao e adicionada) ou um caminho completo, ex: ~/teste/arquivo-zip.
set -u
exec 2>>/tmp/yazi-compress.log
[ -n "${1:-}" ] || { notify-send "Compactar" "nada para compactar"; exit 1; }

fmt="$(printf '%s\n' zip tar.gz tar.zst tar.xz tar.bz2 tar 7z gz | rofi -dmenu -i -p "compactar em" \
  -mesg "$# item(ns): $(basename -- "$1")$([ $# -gt 1 ] && echo ' …')")" || exit 0
[ -n "$fmt" ] || exit 0

if [ $# -eq 1 ]; then base="$(basename -- "$1")"; [ -d "$1" ] || base="${base%.*}"; else base="$(basename -- "$PWD")"; fi
name="$(rofi -dmenu -p "nome ($fmt)" -mesg "só o nome, ou caminho completo (ex: ~/teste/arquivo)" -filter "$base" </dev/null)" || exit 0
[ -n "$name" ] || exit 0
name="${name/#\~/$HOME}"; name="${name%".$fmt"}"
out="$name.$fmt"
case "$out" in /*) ;; *) out="$PWD/$out" ;; esac
mkdir -p -- "$(dirname -- "$out")"
if [ -e "$out" ]; then
  [ "$(printf 'não\nsim\n' | rofi -dmenu -p "$(basename "$out") já existe. Sobrescrever?")" = sim ] || exit 0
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
esac && notify-send "Compactar" "✓ criado: $out" || { notify-send "Compactar" "✗ falhou (veja /tmp/yazi-compress.log)"; exit 1; }
