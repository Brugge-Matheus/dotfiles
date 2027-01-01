#!/usr/bin/env bash
# =====================================================================
#  rofi-clip.sh — aba "Area de transferencia" do launcher (SUPER + Espaco): o historico do cliphist.
#  Modo "script" do rofi.
#
#  COMO USAR
#    escreva para FILTRAR (texto de qualquer item copiado)
#    Enter num item        -> volta para a sua area de transferencia (Ctrl+V cola) e fecha
#    >clear + Ctrl+Enter   -> APAGA todo o historico (e a selecao atual)     (ou  > clear  com espaco + Enter)
#    >del texto + Ctrl+Enter -> apaga os itens que CONTEM "texto" (o rofi nao diz qual linha esta selecionada
#                             quando ha texto digitado, entao apagar um item e feito por trecho do conteudo)
#  Textos viram uma linha; imagens aparecem como miniatura (as 40 mais novas) com a descricao do cliphist.
#
#  Requer: cliphist + wl-clipboard. O historico e alimentado pelos `wl-paste --watch cliphist store` do hyprland.lua
#  (texto e imagem). Chamado pela aba "Area de transferencia" do launcher (rofi/config.rasi).
#
#  Protocolo do modo script do rofi: ROFI_RETV 0 = abrir | 1 = linha escolhida (ROFI_INFO) | 2 = texto digitado ($1)
#  "texto\0info\x1fVALOR\x1ficon\x1fCAMINHO"; imprimir NADA fecha o rofi.
# =====================================================================
set -u
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/rofi-clip"
THUMBS="$CACHE/thumbs"
MAX=300        # linhas na lista
THUMB_N="${ROFI_CLIP_THUMBS:-40}"     # miniaturas de imagem (as mais novas); 0 no Mac, que nao as mostra
mkdir -p "$THUMBS"

ICON=$(printf '\uf0ea')    # U+F0EA clipboard/paste (rotulo da aba), gerado em runtime como nos outros modos
emit_prompt() { printf '\0prompt\x1f%s\n' "$1"; }
emit_msg()    { printf '\0message\x1f%s\n' "$1"; }

HELP="Enter copia o item · >clear + Ctrl+Enter apaga tudo · >del texto apaga os que contêm o texto"

if ! command -v cliphist >/dev/null 2>&1; then
  emit_msg "cliphist não instalado (sudo pacman -S cliphist)"; printf 'instale o cliphist\0nonselectable\x1ftrue\n'; exit 0
fi

list() {
  emit_prompt "$ICON"; emit_msg "${1:-$HELP}"
  local n=0 id rest label icon
  while IFS=$'\t' read -r id rest; do
    [ -n "$id" ] || continue
    n=$((n+1)); [ "$n" -gt "$MAX" ] && break
    icon=""
    case "$rest" in
      "[[ binary data"*)
        label="${rest#\[\[ binary data }"; label="${label% \]\]}"; label="imagem  ${label}"
        if [ "$n" -le "$THUMB_N" ]; then
          [ -s "$THUMBS/$id.png" ] || printf '%s\t' "$id" | cliphist decode > "$THUMBS/$id.png" 2>/dev/null
          [ -s "$THUMBS/$id.png" ] && icon="$THUMBS/$id.png"
        fi ;;
      *) label="$rest" ;;
    esac
    label="${label:0:160}"
    if [ -n "$icon" ]; then printf '%s\0info\x1f%s\x1ficon\x1f%s\n' "$label" "$id" "$icon"
    else printf '%s\0info\x1f%s\n' "$label" "$id"; fi
  done < <(cliphist list)
  if [ "$n" -eq 0 ]; then printf '  — histórico vazio\0nonselectable\x1ftrue\n'; fi
  # limpa miniaturas de itens que ja nao existem mais no historico
  find "$THUMBS" -name '*.png' -mtime +7 -delete 2>/dev/null
}

case "${ROFI_RETV:-0}" in
  0) list ;;
  1|2)
    info="${ROFI_INFO:-}"; sel="${1:-}"
    if [ -n "$info" ] && [ "${info//[0-9]/}" = "" ]; then          # linha escolhida -> copia e fecha
      printf '%s\t' "$info" | cliphist decode | wl-copy
      exit 0
    fi
    case "$sel" in
      *\>*)
        txt="$(printf '%s' "${sel#*>}" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
        case "$txt" in
          clear) cliphist wipe; wl-copy --clear 2>/dev/null; rm -f "$THUMBS"/*.png; list "histórico apagado"; exit 0 ;;
          del\ *) pat="${txt#del }"; k=0
                  while IFS=$'\t' read -r id rest; do
                    [ -n "$id" ] || continue
                    printf '%s\t%s\n' "$id" "$rest" | cliphist delete >/dev/null 2>&1 && k=$((k+1))
                  done < <(cliphist list | grep -iF -- "$pat")
                  list "$k item(ns) com \"$pat\" apagado(s)"; exit 0 ;;
          *) list "comando desconhecido: >$txt   ·   $HELP"; exit 0 ;;
        esac ;;
      *) list "$HELP" ;;
    esac ;;
esac
