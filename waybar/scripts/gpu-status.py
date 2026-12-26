#!/usr/bin/env python3
"""Monitor das placas de video para a waybar (custom/gpu).

Intel (desenha tudo): uso e memoria por processo em /proc/<pid>/fdinfo; clock real e limites em sysfs. Nao precisa de sudo.
NVIDIA: dormindo, so le runtime_status (sysfs), que NAO acorda a placa. Acordada, chama o nvidia-smi no maximo a cada
NV_EVERY s: consultar sem parar impediria a placa de voltar a dormir e gastaria bateria.

Classes CSS: high (uso >= 85%), stuck (clock preso pelo firmware, ver hypr/scripts/gpu-clock-check.sh).
"""
import glob, html, os, subprocess, time
import barlib
from barlib import EVERY, read

RESCAN, NV_EVERY = 5, 20      # medidas entre buscas de processos novos; s entre nvidia-smi
ICON = "\U000f08ae"
ENGINES = (("render", "3D"), ("video", "Vídeo"), ("video-enhance", "Pós-vídeo"), ("copy", "Cópia"), ("compute", "Cálculo"))


def num(path):
    try:
        return int(read(path, "0"))
    except ValueError:
        return 0


def find_card(vendor):
    for c in sorted(glob.glob("/sys/class/drm/card[0-9]")):
        if read(c + "/device/vendor") == vendor:
            return c


INTEL, NVIDIA = find_card("0x8086"), find_card("0x10de")
GT = f"{INTEL}/gt/gt0" if INTEL else ""
CORETEMP = next((os.path.dirname(n) for n in glob.glob("/sys/class/hwmon/*/name") if read(n) == "coretemp"), "")


def scan():
    """fdinfo de todos os clientes DRM do i915 dos processos do usuario."""
    found = []
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            for fd in os.listdir(f"/proc/{pid}/fd"):
                if os.readlink(f"/proc/{pid}/fd/{fd}").startswith("/dev/dri/"):
                    found.append((pid, f"/proc/{pid}/fdinfo/{fd}"))
        except OSError:
            pass
    return found


def sample(fds):
    """{cliente: (pid, {motor: ns}, bytes)}; o mesmo cliente aparece em varios fds, por isso a chave e o id dele."""
    out = {}
    for pid, path in fds:
        info = dict(l.split(":", 1) for l in read(path).splitlines() if ":" in l)
        if info.get("drm-driver", "").strip() != "i915":
            continue
        eng = {e: int(info.get(f"drm-engine-{e}", "0").split()[0]) / int(info.get(f"drm-engine-capacity-{e}", "1"))
               for e, _ in ENGINES}
        mem = 0
        for k, v in info.items():
            if k.startswith("drm-resident-"):
                p = v.split()
                mem += int(p[0]) * {"KiB": 1024, "MiB": 1 << 20, "GiB": 1 << 30}.get(p[1] if len(p) > 1 else "", 1)
        out[info["drm-client-id"].strip()] = (pid, eng, mem)
    return out


class Meter:
    def __init__(self):
        self.fds, self.n, self.prev, self.t = [], 0, None, 0
        self.nv, self.nv_t, self.stuck = None, -1e9, 0
        self.act = self.req = 0

    def clock(self):
        """Pico do intervalo: a GPU dorme entre um quadro e outro, e uma leitura so quase sempre pegaria 0."""
        self.act = max(self.act, num(f"{GT}/rps_act_freq_mhz"))
        self.req = max(self.req, num(f"{GT}/rps_cur_freq_mhz"))

    def nvidia(self):
        if not NVIDIA:
            return None
        if read(NVIDIA + "/device/power/runtime_status") != "active":
            self.nv = None
            return {"on": False}
        if time.monotonic() - self.nv_t >= NV_EVERY:
            self.nv_t = time.monotonic()
            q = "utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,clocks.gr"
            try:
                r = subprocess.run(["nvidia-smi", f"--query-gpu={q}", "--format=csv,noheader,nounits"],
                                   capture_output=True, text=True, timeout=5)
                v = [x.strip() for x in r.stdout.strip().split(",")]
                self.nv = v if r.returncode == 0 and len(v) == 6 else None
            except (OSError, subprocess.TimeoutExpired):
                self.nv = None
        return {"on": True, "v": self.nv}

    def measure(self):
        if self.n % RESCAN == 0:
            self.fds = scan()
        self.n += 1
        now, cur = time.monotonic(), sample(self.fds)
        if self.prev is None or now - self.t > 4 * EVERY:      # primeira medida, ou voltou da suspensao
            self.prev, self.t = cur, now
            time.sleep(0.5)
            now, cur = time.monotonic(), sample(self.fds)
        dt = (now - self.t) * 1e9
        engines, procs, mem = dict.fromkeys((e for e, _ in ENGINES), 0.0), {}, 0
        for cid, (pid, eng, m) in cur.items():
            mem += m
            if cid not in self.prev:
                continue
            for e, ns in eng.items():
                pct = max(0.0, (ns - self.prev[cid][1][e]) / dt * 100)
                engines[e] += pct
                procs[pid] = procs.get(pid, 0) + pct
        self.prev, self.t = cur, now
        engines = {e: min(100, round(v)) for e, v in engines.items()}
        top = [(read(f"/proc/{p}/comm", "?"), round(v)) for p, v in sorted(procs.items(), key=lambda x: -x[1])[:5] if v >= 1]

        self.clock()
        act, req, top_mhz = self.act, self.req, num(f"{GT}/rps_RP0_freq_mhz")
        self.act = self.req = 0
        reasons = [os.path.basename(f)[16:] for f in glob.glob(f"{GT}/throttle_reason_*")
                   if not f.endswith("status") and read(f) == "1"]
        use = max(engines.values())
        # Assinatura do teto do firmware: pede clock alto com a GPU ocupada e recebe quase nada, por varias medidas seguidas
        self.stuck = self.stuck + 1 if use >= 50 and req >= 0.8 * top_mhz and 0 < act <= 0.3 * top_mhz else 0
        return {"use": use, "engines": engines, "top": top, "mem": mem, "act": act, "max": top_mhz, "reasons": reasons,
                "temp": num(f"{CORETEMP}/temp1_input") // 1000, "stuck": self.stuck >= 3, "nv": self.nvidia()}


def render(d):
    text = f"{ICON} {d['use']}%"
    tip = ["<b>Intel UHD</b> (desenha a tela)",
           f"Uso        {d['use']}%",
           f"Clock      {d['act']} de {d['max']} MHz (pico)",
           f"Memória    {d['mem'] / 2**20:.0f} MB (usa a RAM)",
           f"Temp.      {d['temp']}° (mesmo chip da CPU)"]
    tip += [f"{n:<10} {d['engines'][e]}%" for e, n in ENGINES if d["engines"][e]]
    if d["reasons"]:
        tip.append("Limitada por: " + ", ".join(d["reasons"]))
    if d["stuck"]:
        tip.append("<b>CLOCK PRESO: clique para testar</b>")
    if d["top"]:
        tip += ["", "<b>Quem está usando</b>"] + [f"{html.escape(n[:16]):<16} {v}%" for n, v in d["top"]]
    nv = d["nv"]
    if nv:
        tip += ["", "<b>NVIDIA</b>"]
        if not nv["on"]:
            tip.append("Dormindo (sem gastar bateria)")
        elif nv["v"]:
            u, mu, mt, t, w, c = nv["v"]
            text += f"  NV {u}%"
            tip += [f"Uso        {u}%", f"Clock      {c} MHz", f"Memória    {mu} de {mt} MB", f"Temp.      {t}°", f"Consumo    {w} W"]
        else:
            text += "  NV"
            tip.append("Acordada")
    return barlib.line(text, tip, {"stuck": d["stuck"], "high": d["use"] >= 85})


if __name__ == "__main__":
    if INTEL:
        meter = Meter()
        barlib.run("gpu", lambda: render(meter.measure()), meter.clock)
    else:
        print('{"text": ""}', flush=True)
        time.sleep(1e9)                     # sem GPU Intel: some da barra, sem ficar reiniciando
