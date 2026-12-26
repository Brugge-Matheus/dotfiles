"""Laco comum dos monitores continuos da waybar (cpu-, mem- e gpu-status.py).

Ha uma waybar por monitor, cada uma com seu processo: o primeiro a pegar a trava mede e grava em $XDG_RUNTIME_DIR/waybar;
os outros so leem. A linha JSON so e impressa quando muda, para nao redesenhar a barra a toa.
"""
import fcntl, json, os, time

EVERY = 3        # segundos entre medidas
RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp") + "/waybar"


def read(path, default=""):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return default


def line(text, tip, classes):
    """classes: {nome: ligada?}"""
    return json.dumps({"text": text, "tooltip": "<tt>" + "\n".join(tip) + "</tt>",
                       "class": [c for c, on in classes.items() if on]}, ensure_ascii=False)


def run(name, measure, tick=None):
    """measure() -> linha JSON. tick(), se houver, e chamado 4x por segundo entre as medidas."""
    os.makedirs(RUN, exist_ok=True)
    state, parent, last, leader = f"{RUN}/{name}.json", os.getppid(), None, False
    lock = open(f"{RUN}/{name}.lock", "w")
    try:
        while os.getppid() == parent:       # a waybar e morta com SIGKILL: sem isto sobrariam processos orfaos
            if not leader:
                try:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    leader = True
                except OSError:
                    pass
            if leader:
                out = measure()
                with open(state + ".tmp", "w") as f:
                    f.write(out)
                os.replace(state + ".tmp", state)
            else:
                out = read(state)
            if out and out != last:
                print(out, flush=True)
                last = out
            if leader and tick:
                for _ in range(EVERY * 4):
                    time.sleep(0.25)
                    tick()
            else:
                time.sleep(EVERY)
    except (BrokenPipeError, KeyboardInterrupt):
        os._exit(0)
