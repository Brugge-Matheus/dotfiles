#!/usr/bin/env bash
# =====================================================================
#  lock.sh — trava a sessao com hyprlock de forma RESILIENTE.
#
#  Por que existir: um "hl.exec_cmd(hyprlock)" simples roda o hyprlock UMA
#  vez. Se ele travar ou for morto (crash, kill -9), o desktop fica exposto
#  sem senha. Como o boot e por autologin (sem senha no tty1), o hyprlock e
#  a UNICA porta -> ele precisa se comportar como uma tela de login de fato:
#  se morrer sem autenticar, RELANCA. So libera a sessao quando o usuario
#  digita a senha certa (hyprlock sai com 0).
#
#  Usado em 3 lugares (todos passam por aqui p/ ganhar a resiliencia):
#   - autostart do hyprland.lua (trava no boot)
#   - SUPER+L  -> loginctl lock-session -> hypridle lock_cmd
#   - idle/antes de suspender -> hypridle lock_cmd
# =====================================================================
set -u

# Ja existe um hyprlock rodando? (ex.: idle disparando enquanto ja travado)
# Nao duplica a tela — apenas confirma que esta travado.
pidof hyprlock >/dev/null 2>&1 && exit 0

LOGDIR="$HOME/.cache/hyprlock"; mkdir -p "$LOGDIR"
LOG="$LOGDIR/hyprlock.log"          # stderr do hyprlock da ultima execucao
CRASHLOG="$LOGDIR/crashes.log"      # 1 linha por morte inesperada (hora, codigo, sinal)

while :; do
  start=$(date +%s)
  # Guarda o log da execucao anterior (so a ultima) p/ nao perder a evidencia do crash.
  [ -s "$LOG" ] && mv -f "$LOG" "$LOG.prev"
  # --grace 0: exige a senha imediatamente (sem janela de desbloqueio sem senha).
  # Nesta versao do hyprlock 'grace' so existe via CLI, nao no config.
  # --verbose: log detalhado (so em arquivo) p/ diagnosticar crashes.
  hyprlock --grace 0 --verbose "$@" >"$LOG" 2>&1
  rc=$?
  [ "$rc" -eq 0 ] && exit 0          # exit 0 = senha correta -> libera a sessao

  # Saiu != 0 = morreu SEM desbloquear (crash/kill). Registra e relanca p/ nao
  # expor o desktop. rc>128 = morto por sinal (rc-128): 11=SEGV, 6=ABRT, 9=KILL.
  sig=""; [ "$rc" -gt 128 ] && sig=" sinal=$((rc-128))($(kill -l $((rc-128)) 2>/dev/null))"
  printf '%s | hyprlock morreu: rc=%s%s | viveu %ss | ultimas linhas:\n' \
    "$(date '+%F %T')" "$rc" "$sig" "$(( $(date +%s) - start ))" >>"$CRASHLOG"
  tail -n 15 "$LOG" | sed 's/^/    /' >>"$CRASHLOG"
  [ "$(stat -c %s "$CRASHLOG" 2>/dev/null || echo 0)" -gt 262144 ] && tail -c 131072 "$CRASHLOG" >"$CRASHLOG.tmp" && mv "$CRASHLOG.tmp" "$CRASHLOG"

  # Se caiu rapido demais (ex.: erro de config), espera p/ nao consumir CPU
  # num loop apertado.
  [ $(( $(date +%s) - start )) -lt 2 ] && sleep 2
done
