#!/usr/bin/env python3
"""Memoria, swap e disco para a waybar (custom/memory).

Texto: RAM usada + swap ocupada; quando ha troca acontecendo AGORA, mostra tambem a velocidade (pswpin/pswpout do kernel).
A swap desta maquina e zram: fica comprimida na propria RAM, nao no disco. O tooltip mostra quanto ela ocupa de verdade.
Disco: sempre no tooltip; na barra so aparece a partir de DISK_WARN % (ambar) e DISK_CRIT % (vermelho).
Classes CSS: swapping (trocando agora), critical (menos de 10% de RAM disponivel).
"""
import glob, os, time
import barlib

DISK_WARN, DISK_CRIT = 85, 95
PAGE = os.sysconf("SC_PAGE_SIZE")
RAM, SWAP = "\uf0e4", "\U000f04e1"
DISK = "\U000f02ca"


def table(path):
    with open(path) as f:
        return {p[0].rstrip(":"): int(p[1]) for p in map(str.split, f) if len(p) > 1 and p[1].isdigit()}


def size(b):
    return f"{b / 2**30:.1f}G" if b >= 2**30 else f"{b / 2**20:.0f}M"


def zram():
    raw = used = 0
    for p in glob.glob("/sys/block/zram*/mm_stat"):
        with open(p) as f:
            v = f.read().split()
        raw, used = raw + int(v[0]), used + int(v[2])
    return raw, used


def pressure():
    try:
        with open("/proc/pressure/memory") as f:
            return float(f.readline().split("avg10=")[1].split()[0])
    except (OSError, IndexError):
        return 0.0


def disk():
    """(ocupado, total util, livre, %) da raiz, na mesma conta do df (a /home fica no mesmo volume)."""
    d = os.statvfs("/")
    used, free = (d.f_blocks - d.f_bfree) * d.f_frsize, d.f_bavail * d.f_frsize
    return used, used + free, free, -(-100 * used // (used + free))


class Meter:
    def __init__(self):
        self.v, self.t = table("/proc/vmstat"), time.monotonic()

    def measure(self):
        m = {k: x * 1024 for k, x in table("/proc/meminfo").items()}
        v, t = table("/proc/vmstat"), time.monotonic()
        dt = max(t - self.t, 0.001)
        out, back = ((v[k] - self.v[k]) * PAGE / dt for k in ("pswpout", "pswpin"))
        self.v, self.t = v, t
        used, swap = m["MemTotal"] - m["MemAvailable"], m["SwapTotal"] - m["SwapFree"]
        moving = out + back >= 100 * 1024                    # ignora ruido de poucas paginas
        text = f"{RAM} {used / 2**30:.1f}G  {SWAP} {size(swap)}"
        if moving:
            text += f" {size(out + back)}/s"
        d_used, d_total, d_free, d_pct = disk()
        if d_pct >= DISK_WARN:
            text += f"  <span color='{'#c87067' if d_pct >= DISK_CRIT else '#d6a84a'}'>{DISK} {d_pct}%</span>"
        raw, real = zram()
        tip = ["<b>Memória</b>",
               f"Usada       {size(used)} de {size(m['MemTotal'])}",
               f"Disponível  {size(m['MemAvailable'])}",
               f"Cache       {size(m['Cached'] + m['Buffers'] + m['SReclaimable'])} (liberado se precisar)",
               "", "<b>Swap</b>",
               f"Ocupada     {size(swap)} de {size(m['SwapTotal'])}",
               f"Saindo      {size(out)}/s (RAM → swap)",
               f"Voltando    {size(back)}/s (swap → RAM)"]
        if swap and raw:
            tip.append(f"Comprimida  {size(raw)} ocupa {size(real)} de RAM")
        tip += ["", f"Tempo travado por falta de RAM: {pressure():.0f}%",
                "", "<b>Disco</b>",
                f"Ocupado     {size(d_used)} de {size(d_total)} ({d_pct}%)",
                f"Livre       {size(d_free)}"]
        return barlib.line(text, tip, {"swapping": moving, "critical": m["MemAvailable"] < 0.1 * m["MemTotal"]})


if __name__ == "__main__":
    barlib.run("memory", Meter().measure)
