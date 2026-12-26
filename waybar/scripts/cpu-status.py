#!/usr/bin/env python3
"""CPU para a waybar (custom/cpu): uso total na barra; ao passar o mouse, cada nucleo (em 2 colunas) e os programas que mais pesam.

Processos do mesmo programa sao somados (navegador e Electron abrem dezenas). As porcentagens sao da maquina inteira, na
mesma escala do numero da barra: um nucleo cheio vale 100/n.
Classe CSS: high (uso >= 85%).
"""
import html, os, re, time
import barlib
from barlib import read

ICON, TOP = "\uf2db", 6
NCPU, HZ = os.cpu_count(), os.sysconf("SC_CLK_TCK")
# interpretadores: o nome sozinho nao diz qual programa e, entao vale o do script
INTERPRETER = re.compile(r"(python|bash|sh|zsh|dash|node|ruby|php|perl|electron)[\d.-]*")


def usage():
    """{"cpu": (total, ocioso), "cpu0": ..., ...}: a maquina inteira e cada nucleo"""
    out = {}
    for l in read("/proc/stat").splitlines():
        if l.startswith("cpu"):
            name, *v = l.split()
            v = [int(x) for x in v[:8]]
            out[name] = (sum(v), v[3] + v[4])       # tudo, ocioso + iowait
    return out


def percent(new, old):
    return min(100, max(0, round(100 * (1 - (new[1] - old[1]) / max(new[0] - old[0], 1)))))


def two_columns(cells):
    half = (len(cells) + 1) // 2
    return ["    ".join(cells[i::half]) for i in range(half)]


def times():
    """{(pid, inicio): ticks de CPU}"""
    out = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        s = read(f"/proc/{pid}/stat")
        if s:
            f = s.rsplit(")", 1)[1].split()
            out[(pid, f[19])] = int(f[11]) + int(f[12])
    return out


def exe_of(pid):
    try:
        return os.path.basename(os.readlink(f"/proc/{pid}/exe")).removesuffix(" (deleted)")
    except OSError:                         # processo do root ou do kernel
        return ""


def app_name(pid):
    exe = exe_of(pid)
    if not exe:
        return read(f"/proc/{pid}/comm", "?")
    if re.fullmatch(r"v?[\d.]+", exe):      # executavel com nome de versao (ex.: .../claude/versions/2.1.0)
        return read(f"/proc/{pid}/comm", exe)
    if INTERPRETER.fullmatch(exe):
        # o Electron reescreve a linha de comando trocando os separadores nulos por espacos
        for a in re.split("[\0 ]" if exe.startswith("electron") else "\0", read(f"/proc/{pid}/cmdline"))[1:]:
            if a in ("-c", "-e", "-m"):     # codigo na linha de comando: fica o nome do interpretador
                break
            if a and not a.startswith("-"):
                p = a.rstrip("/").split("/")
                return p[-2] if p[-1] in ("app.asar", "app", "index.js", "main.js") and len(p) > 1 else p[-1]
        if exe.startswith("electron"):      # processo auxiliar: vale o nome do aplicativo que o abriu
            ppid = re.search(r"PPid:\s+(\d+)", read(f"/proc/{pid}/status"))
            up = app_name(ppid[1]) if ppid and ppid[1] != "1" else ""
            if up and exe_of(ppid[1]) == exe:
                return up
    return exe


class Meter:
    def __init__(self):
        self.names, self.cpu, self.procs, self.t = {}, usage(), times(), time.monotonic()
        time.sleep(0.5)

    def measure(self):
        cpu, procs, now = usage(), times(), time.monotonic()
        dt = max(now - self.t, 0.001)
        pct = {k: percent(v, self.cpu.get(k, (0, 0))) for k, v in cpu.items()}
        use = pct.pop("cpu")
        cores = [f"{k[3:]:>2} {v:3}%" for k, v in pct.items()]
        apps = {}
        for key, ticks in procs.items():
            d = ticks - self.procs.get(key, 0 if self.names else ticks)
            if d > 0:
                name = self.names.get(key) or self.names.setdefault(key, app_name(key[0]))
                apps[name] = apps.get(name, 0) + d / HZ / dt / NCPU * 100
        self.names = {k: n for k, n in self.names.items() if k in procs}
        self.cpu, self.procs, self.t = cpu, procs, now
        top = [(n, v) for n, v in sorted(apps.items(), key=lambda x: -x[1])[:TOP] if v >= 0.1]
        tip = [f"<b>CPU</b>  {use}%", "", "<b>Núcleos</b>", *two_columns(cores), "", "<b>Quem está usando</b>"]
        tip += [f"{html.escape(n[:20]):<20} {v:5.1f}%" for n, v in top] or ["ninguém no momento"]
        return barlib.line(f"{ICON} {use}%", tip, {"high": use >= 85})


if __name__ == "__main__":
    barlib.run("cpu", Meter().measure)
