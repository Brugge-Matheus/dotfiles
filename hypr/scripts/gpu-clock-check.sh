#!/usr/bin/env bash
# Verifica se a GPU Intel esta presa em clock baixo (sem root, alguns segundos).
# Sintoma: driver pede 1400 MHz e ela fica em 300 -> video em tela cheia engasga.
# Uso: rode apos reiniciar e apos acordar da suspensao. Historico em ~/.cache/gpu-clock.log
G=(/sys/class/drm/card*/gt/gt0/rps_act_freq_mhz); G="${G[0]%/*}"
OUT="$(mktemp)"; trap 'rm -f "$OUT"' EXIT
timeout 15 ffmpeg -nostdin -v error -init_hw_device vaapi=v:/dev/dri/renderD128 -filter_hw_device v \
  -f lavfi -i testsrc2=s=1280x720:r=60 -frames:v 60 \
  -vf 'format=nv12,hwupload,scale_vaapi=3840:2160' \
  -f null - >"$OUT" 2>&1 &
P=$!; max=0
S=$(date +%s%N)
while kill -0 "$P" 2>/dev/null; do
  f=$(cat "$G/rps_act_freq_mhz"); [ "$f" -gt "$max" ] && max=$f; sleep 0.05
done
wait "$P"; rc=$?; ms=$(( ($(date +%s%N) - S) / 1000000 ))
lim=$(cat "$G/rps_max_freq_mhz")
if [ "$rc" -ne 0 ]; then st="ERRO no teste (rc=$rc)"; cat "$OUT"
elif [ "$max" -le $((lim / 2)) ]; then st="PRESA"; else st="OK"; fi
n=$(journalctl -b -k -q --no-pager -g 'PM: suspend exit' 2>/dev/null | wc -l)
printf '%s  %s  clock max %s/%s MHz  60 quadros 4K em %s ms  suspensoes neste boot: %s\n' \
  "$(date '+%F %T')" "$st" "$max" "$lim" "$ms" "$n" | tee -a ~/.cache/gpu-clock.log
