#!/usr/bin/env bash
# extract.sh — descompacta os arquivos selecionados no yazi (tecla E) para uma PASTA com o nome do arquivo
# (nunca espalha os arquivos soltos no diretorio atual). bsdtar le zip/rar/7z/tar.*/iso etc.
set -u
# yazi passa %s: os selecionados, ou o item sob o cursor se nada estiver marcado.
rc=0
for f in "$@"; do
  name="$(basename -- "$f")"; dir="${name%.*}"; case "$name" in *.tar.*) dir="${name%.tar.*}" ;; esac
  d="$dir"; n=1; while [ -e "$d" ]; do n=$((n+1)); d="$dir-$n"; done   # nao sobrescreve pasta existente
  mkdir -p -- "$d"
  if bsdtar -xf "$f" -C "$d" 2>/tmp/yazi-extract.err || { command -v 7z >/dev/null && 7z x -y -o"$d" "$f" >/dev/null 2>&1; }; then
    echo "✓ $name → $d/"
  else
    echo "✗ falhou: $name"; cat /tmp/yazi-extract.err 2>/dev/null; rmdir "$d" 2>/dev/null; rc=1
  fi
done
[ $rc -eq 0 ] && sleep 0.8 || read -rn1 -p "[tecla fecha] "
exit $rc
