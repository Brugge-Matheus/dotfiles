#!/usr/bin/env bash
# Daemon: mantem o wallpaper (awww) vivo nos DOIS monitores.
# Problema: apos suspender/hotplug do HDMI/mudar monitores no nwg-displays o awww-daemon continua vivo mas perde as
# superficies dos monitores, e volta o fundo cru do Hyprland. Aqui reaplicamos o wallpaper (wallpaper-restore.sh --fresh)
# quando:  (1) monitor adicionado/removido ou config recarregada  (2) o computador acorda da suspensao
# (relogio de parede salta em relacao ao relogio monotonico). Espera 5 s de calma antes de agir (o HDMI "pisca" varias
# vezes ao acordar) e roda mais uma vez 12 s depois do ultimo evento, p/ pegar o monitor que volta atrasado.
# Servico: hypr/wallpaper-watch.service (Restart=always). Log: ~/.cache/wallpaper-watch.log
exec python3 -u <<'PY'
import socket, os, time, subprocess, select, json

rt  = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
RESTORE = os.path.expanduser("~/.config/waybar/scripts/wallpaper-restore.sh")
LOG = os.path.expanduser("~/.cache/wallpaper-watch.log")
EV = ("monitoradded", "monitoraddedv2", "monitorremoved", "monitorremovedv2", "configreloaded")

def log(m):
    with open(LOG, "a") as f: f.write(time.strftime("%F %T ") + m + "\n")

def find_sock():
    d = f"{rt}/hypr"
    his = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    p = f"{d}/{his}/.socket2.sock"
    if his and os.path.exists(p): return p
    c = [x for x in (os.listdir(d) if os.path.isdir(d) else []) if os.path.exists(f"{d}/{x}/.socket2.sock")]
    c.sort(key=lambda x: os.path.getmtime(f"{d}/{x}/.socket2.sock"))
    return f"{d}/{c[-1]}/.socket2.sock" if c else p

def apply(why):
    log(f"restaurando wallpaper ({why})")
    subprocess.run([RESTORE, "--fresh"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def healthy():
    """True se TODO monitor ativo tem a camada do awww com alpha 1. Falso = wallpaper invisivel (aparece o fundo cru
    do Hyprland naquele monitor): ja vimos a camada nascer com alpha 0 quando o daemon sobe no meio do re-modeset."""
    try:
        mons = [m["name"] for m in json.loads(subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True, timeout=3).stdout)]
        lay = json.loads(subprocess.run(["hyprctl", "layers", "-j"], capture_output=True, text=True, timeout=3).stdout)
    except Exception:
        return True                      # nao deu pra medir: nao mexe
    for n in mons:
        ok = any(l.get("namespace") == "awww-daemon" and l.get("alpha", 0) >= 1
                 for ls in (lay.get(n, {}).get("levels") or {}).values() for l in ls)
        if not ok:
            return False
    return True

def run():
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.connect(find_sock())
    buf = b""; due = []          # horarios agendados p/ reaplicar
    last_skew = time.time() - time.monotonic()
    reason = ""
    bad = 0; last_check = 0.0; last_apply = 0.0
    while True:
        r, _, _ = select.select([s], [], [], 2)
        now = time.time()
        skew = now - time.monotonic()
        if skew - last_skew > 5:                       # dormiu: relogio de parede andou, o monotonico nao
            reason = "acordou da suspensao"; due = [now + 6, now + 18]
        last_skew = skew
        if r:
            d = s.recv(65536)
            if not d: return
            buf += d
            *lines, buf = buf.split(b"\n")
            for l in lines:
                if l.decode(errors="ignore").split(">>")[0] in EV:
                    reason = reason or "evento de monitor"; due = [now + 5, now + 12]
        if due and now >= due[0]:
            due.pop(0); apply(reason); last_apply = time.time()
            if not due: reason = ""
        # vigia de saude: 2 checagens ruins seguidas (3 s) e ha mais de 8 s da ultima restauracao -> restaura
        if not due and now - last_check >= 3:
            last_check = now
            bad = 0 if healthy() else bad + 1
            if bad >= 2 and now - last_apply > 8:
                bad = 0; apply("camada do wallpaper invisivel/ausente"); last_apply = time.time()

while True:
    try: run()
    except Exception as e: log(f"erro: {e}")
    time.sleep(1)
PY
