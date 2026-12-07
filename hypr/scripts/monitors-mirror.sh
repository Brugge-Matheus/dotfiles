#!/usr/bin/env bash
# monitors-mirror.sh — espelha o notebook (eDP-1) no monitor externo (HDMI-A-1) e desfaz, SEM mexer nos arquivos.
#   monitors-mirror.sh [toggle|on|off]
# Vale so ate o proximo `hyprctl reload`/login (monitors.lua continua sendo o layout "de verdade"), entao
# nunca deixa a maquina presa num estado quebrado. Seguro p/ apresentacao: desfazer = rodar de novo ou SUPER+SHIFT+R.
# Obs.: nwg-displays NAO desenha o monitor espelhado (ele some do canvas); por isso use este atalho p/ espelhar.
set -u
SRC="eDP-1"; DST="HDMI-A-1"
state() { hyprctl monitors all -j | python3 -c "
import json,sys
m={x['name']:x for x in json.load(sys.stdin)}
print('on' if m.get('$SRC',{}).get('mirrorOf','none') not in ('none','',None) else 'off')"; }
have() { hyprctl monitors all -j | grep -q "\"name\": \"$DST\""; }
case "${1:-toggle}" in toggle) [ "$(state)" = on ] && a=off || a=on ;; on|off) a="$1" ;; *) echo "uso: $0 [toggle|on|off]"; exit 1 ;; esac
if [ "$a" = on ]; then
  have || { notify-send "Espelhar" "$DST não está conectado"; exit 1; }
  hyprctl eval "hl.monitor({ output = \"$SRC\", mode = \"1920x1080@60.0\", position = \"auto\", scale = 1.0, mirror = \"$DST\" })" >/dev/null
  notify-send "Espelhar" "$SRC espelha $DST"
else
  hyprctl reload >/dev/null   # relê monitors.lua: volta ao layout salvo (lado a lado)
  notify-send "Espelhar" "monitores estendidos de novo"
fi

# o re-modeset derruba as superficies do awww-daemon (wallpaper volta pro fundo cru do Hyprland): refaz
sleep 1.5; ~/.config/waybar/scripts/wallpaper-restore.sh --fresh >/dev/null 2>&1
