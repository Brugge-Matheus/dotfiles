#!/usr/bin/env bash
# Menu do SUPER + . : tudo o que tem atalho, para escolher sem decorar. "tab:" troca de aba (tratado no launcher).
set -u
G="~/.config/omniwm/launcher/bin/ghostty"
# id | icone (codigo Nerd Font em bytes) | nome | atalho | comando
ITEMS=(
'tab:apps|\xef\x80\x89|Apps|Option + Espaço|'
'tab:files|\xef\x81\xbc|Arquivos e pastas|Option + Shift + E|'
'tab:cmds|\xef\x84\xa0|Comandos e ações do sistema||'
'tab:win|\xef\x8b\x90|Janelas e processos||'
'tab:calc|\xef\x87\xac|Calculadora dev|Option + =|'
'tab:trans|\xef\x86\xab|Tradutor PT/EN|Option + T|'
'tab:clip|\xef\x83\xaa|Área de transferência|Option + Shift + V|'
"term|\xef\x84\xa0|Terminal|Option + Q|$G"
"yazi|\xef\x81\xbb|Yazi|Option + Y|$G -e yazi"
'finder|\xef\x81\xbb|Finder|Option + E|open "$HOME"'
"btop|\xef\x8b\x9b|Monitor do sistema (btop)|clique na CPU|$G -e btop"
'region|\xef\x80\xb0|Print de uma região|Option + Shift + P|print-tela region'
'full|\xef\x80\xb0|Print da tela cheia|Option + Ctrl + P|print-tela full'
'window|\xef\x80\xb0|Print de uma janela|Option + Ctrl + Shift + P|print-tela window'
'over|\xef\x80\x89|Visão geral das workspaces|Option + Tab|omniwmctl command toggle-overview'
'fs|\xef\x8b\x90|Janela em tela cheia|Option + V|omniwmctl command toggle-fullscreen'
'float|\xef\x8b\x92|Flutuar / devolver a janela|Option + Shift + Espaço|omniwmctl command toggle-focused-window-floating'
'split|\xef\x83\x9b|Alternar a direção do split|Option + J|omniwmctl command toggle-split'
'scratch|\xef\x8b\x92|Scratchpad|Option + S|omniwmctl command scratchpad toggle 1'
'menus|\xef\x83\x89|Menus do app ativo|Option + Shift + M|omniwmctl command open-menu-anywhere'
'lock|\xef\x80\xa3|Bloquear a tela|Option + L|bloquear-tela'
'sound|\xef\x80\xa8|Ajustes de som|Option + M|open x-apple.systempreferences:com.apple.Sound-Settings.extension'
'wall|\xef\x80\xbe|Trocar wallpaper|Option + W|open x-apple.systempreferences:com.apple.Wallpaper-Settings.extension'
'prefs|\xef\x80\x93|Ajustes do Mac|Option + ,|open -b com.apple.systempreferences'
)
if [ "${ROFI_RETV:-0}" = 1 ]; then
  for i in "${ITEMS[@]}"; do
    IFS='|' read -r id _ _ _ cmd <<<"$i"
    [ "$id" = "$ROFI_INFO" ] && { setsid -f sh -c "$cmd"; exit 0; }
  done
fi
printf '\0markup-rows\x1ftrue\n'
for i in "${ITEMS[@]}"; do
  IFS='|' read -r id icon name key _ <<<"$i"
  printf "$icon  %s  <span foreground=\"#55555a\">%s</span>\0info\x1f%s\n" "$name" "$key" "$id"
done
