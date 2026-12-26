#!/usr/bin/env bash
# =====================================================================
#  FASE 10 — Teto de clock da GPU Intel imposto pelo firmware (Avell A50i)
#  Rodar com:  sudo bash arch/install/10-gpu-clock.sh
#  Desfazer:   sudo bash arch/install/10-gpu-clock.sh --remover
#
#  Problema: o firmware (base Clevo) grava 300 MHz em RP_STATE_LIMITS ja no
#  boot. O i915 pede 1400 MHz e e ignorado -> video e animacoes engasgam.
#
#  O que faz (idempotente):
#   1. DETECTA: outro hardware, ou sem o teto -> NAO instala nada
#   2. Se o teto existe: instala o gpu-unlock.service, que o remove agora, a
#      cada boot e ao acordar da suspensao
#   3. Se ja estava instalado: so atualiza os arquivos
#  Detalhes: arch/README.md, secao "GPU Intel presa em 300 MHz".
# =====================================================================
set -uo pipefail

log_info() { printf "\033[1;34m[INFO]\033[0m  %s\n" "$1"; }
log_ok()   { printf "\033[1;32m[OK]\033[0m    %s\n" "$1"; }
log_warn() { printf "\033[1;33m[WARN]\033[0m  %s\n" "$1"; }
log_err()  { printf "\033[1;31m[ERROR]\033[0m %s\n" "$1"; }

[ "$(id -u)" -eq 0 ] || { log_err "Rode como root: sudo bash $0"; exit 1; }

HYPR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../hypr" && pwd)"
BIN=/usr/local/sbin/gpu-unlock
UNIT=/etc/systemd/system/gpu-unlock.service

if [ "${1:-}" = "--remover" ]; then
  systemctl disable gpu-unlock.service 2>/dev/null
  rm -f "$UNIT" "$BIN"
  systemctl daemon-reload
  log_ok "Removido. Reinicie para voltar ao valor do firmware."
  exit 0
fi

# ---------------------------------------------------------------------
# 1. Deteccao (so leitura)
# ---------------------------------------------------------------------
if [ -f "$UNIT" ]; then
  # com o servico ativo o teto ja foi removido neste boot: nao da p/ "detectar" de novo
  log_info "gpu-unlock ja instalado: atualizando os arquivos."
else
  log_info "Verificando se o firmware limita a GPU Intel..."
  /usr/bin/python3 -I "$HYPR/scripts/gpu-unlock.py" --checar
  case $? in
    10) log_warn "Teto do firmware encontrado: instalando a correcao." ;;
    0)  log_ok "GPU sem teto do firmware: nada a fazer."
        log_info "(Se voce o removeu a mao neste boot, reinicie e rode de novo.)"
        exit 0 ;;
    20) log_ok "Nao se aplica a este hardware: nada a fazer."; exit 0 ;;
    *)  log_err "Nao consegui verificar; nada foi instalado."; exit 1 ;;
  esac
fi

# ---------------------------------------------------------------------
# 2. Instalacao (copia do root: servico root nao executa arquivo que o usuario edita)
# ---------------------------------------------------------------------
install -o root -g root -m 755 "$HYPR/scripts/gpu-unlock.py" "$BIN" \
  && install -o root -g root -m 644 "$HYPR/gpu-unlock.service" "$UNIT" \
  && systemctl daemon-reload \
  && systemctl enable gpu-unlock.service \
  && systemctl restart gpu-unlock.service || { log_err "Falha ao instalar o servico."; exit 1; }

# ---------------------------------------------------------------------
# 3. Confere
# ---------------------------------------------------------------------
sleep 2
if /usr/bin/python3 -I "$BIN" --checar; then
  log_ok "GPU liberada. Teste (sem sudo): ~/.config/hypr/scripts/gpu-clock-check.sh"
else
  log_err "O teto continua. Veja: journalctl -b -u gpu-unlock.service"
  exit 1
fi
