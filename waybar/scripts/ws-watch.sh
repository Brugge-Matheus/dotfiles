#!/usr/bin/env bash
# Daemon leve: escuta os eventos do Hyprland (socket2), calcula UMA vez o estado dos botoes de
# workspace e grava um JSON por botao em $XDG_RUNTIME_DIR/waybar/ws/N.json; depois manda a waybar
# atualizar os modulos custom/ws* (todos com "signal": 9) via SIGRTMIN+9.
# Os botoes (ws-button.sh) so LEEM esse arquivo: zero hyprctl/python por botao. Antes, cada evento
# (ex.: o mouse cruzando de um monitor para o outro = focusedmon) criava ~30 processos e 20 chamadas
# IPC ao Hyprland -> engasgos em video/animacoes. Aqui nao ha fork nenhum (IPC por socket direto).
# Iniciado no autostart do hyprland.lua. Reconecta sozinho se o socket cair.
exec python3 -I <<'PY'
import socket, os, time, json, signal, select

rt  = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
OUT = f"{rt}/waybar/ws"
os.makedirs(OUT, exist_ok=True)

def hypr_dir():
    """diretorio da instancia atual do Hyprland (a variavel pode faltar/estar velha como servico)"""
    his = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    if his and os.path.exists(f"{rt}/hypr/{his}/.socket2.sock"):
        return f"{rt}/hypr/{his}"
    d = f"{rt}/hypr"
    c = [x for x in (os.listdir(d) if os.path.isdir(d) else []) if os.path.exists(f"{d}/{x}/.socket2.sock")]
    c.sort(key=lambda x: os.path.getmtime(f"{d}/{x}/.socket2.sock"))
    return f"{d}/{c[-1]}" if c else f"{d}/{his}"

def query(cmd):
    s = socket.socket(socket.AF_UNIX)
    s.settimeout(2)
    s.connect(hypr_dir() + "/.socket.sock")
    s.sendall(cmd.encode())
    b = b""
    while True:
        x = s.recv(65536)
        if not x: break
        b += x
    s.close()
    return json.loads(b or b"null")

# NAO inclui "activewindowv2": trocar o foco entre janelas nao muda o estado dos botoes.
EV = ("workspace", "createworkspace", "destroyworkspace", "moveworkspace",
      "openwindow", "closewindow", "movewindow", "focusedmon")
DEBOUNCE = 0.15  # junta rajadas de eventos numa unica atualizacao
last = {}

def write_state():
    try:
        wss = query("j/workspaces") or []
        act = (query("j/activeworkspace") or {}).get("id")
    except Exception:
        return False
    windows = {w.get("id"): w.get("windows", 0) for w in wss}
    changed = False
    for n in range(1, 11):
        if n == act:
            j = {"text": str(n), "tooltip": f"Workspace {n} (ativo)", "class": "active"}
        elif windows.get(n, 0) > 0:
            j = {"text": str(n), "tooltip": f"Workspace {n}", "class": "occupied"}
        else:
            j = {"text": "", "class": "empty"}
        txt = json.dumps(j)
        if last.get(n) != txt:               # so reescreve/avisa se algo mudou de fato
            last[n] = txt
            changed = True
            with open(f"{OUT}/{n}.tmp", "w") as f: f.write(txt + "\n")
            os.replace(f"{OUT}/{n}.tmp", f"{OUT}/{n}.json")
    return changed

def signal_waybar():
    for p in os.listdir("/proc"):
        if p.isdigit():
            try:
                if open(f"/proc/{p}/comm").read().strip() == "waybar":
                    os.kill(int(p), signal.SIGRTMIN + 9)
            except Exception: pass

def refresh():
    if write_state(): signal_waybar()

while True:
    try:
        s = socket.socket(socket.AF_UNIX)
        s.connect(hypr_dir() + "/.socket2.sock")
    except Exception:
        time.sleep(1); continue
    buf = b""
    last.clear(); write_state(); signal_waybar()
    try:
        pending = False
        while True:
            ready, _, _ = select.select([s], [], [], DEBOUNCE if pending else None)
            if not ready:
                pending = False
                refresh()
                continue
            data = s.recv(4096)
            if not data:
                break
            buf += data
            while b"\n" in buf:
                line, buf = buf.split(b"\n", 1)
                ev = line.decode("utf-8", "ignore").split(">>", 1)[0]
                if ev in EV:
                    pending = True
    except Exception:
        pass
    time.sleep(1)
PY
