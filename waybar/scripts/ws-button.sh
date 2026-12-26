#!/usr/bin/env bash
# Botao de um workspace (modulo custom/wsN). Saida JSON p/ waybar.
# Mostra o numero se o workspace esta OCUPADO (tem janela) ou e o ATIVO;
# caso contrario devolve vazio + classe "empty" (o CSS colapsa -> some).
# O estado e calculado UMA vez pelo ws-watch.sh e lido daqui (sem hyprctl/python por botao).
# Clique (no config) troca via hl.dsp.focus -> funciona na build Lua e warpa o cursor.
N="${1:?uso: ws-button.sh <numero>}"
F="${XDG_RUNTIME_DIR:-/run/user/$UID}/waybar/ws/$N.json"
if [ -r "$F" ]; then
  IFS= read -r line < "$F" && { printf '%s\n' "$line"; exit 0; }
fi
printf '{"text": "", "class": "empty"}\n'
