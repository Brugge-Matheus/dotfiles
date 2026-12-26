#!/usr/bin/env python3
"""Remove o teto de clock que o firmware (Clevo/Avell A50i) impoe a GPU Intel.

O firmware grava 300 MHz em RP_STATE_LIMITS (MCHBAR+0x5994, bits 7:0, unidade de 50 MHz). Esse teto vale ACIMA do
driver: o i915 pede 1400 MHz e o hardware entrega 300 -> video/animacoes engasgam.
E so um TETO: a GPU continua baixando o clock quando ociosa e respeitando temperatura e energia.
Um reboot sempre devolve o valor do firmware. Ideia: github.com/Soralith/Clevo-iGPU-Unlock

  sudo gpu-unlock.py            so LE e mostra
  sudo gpu-unlock.py --checar   so le; codigo de saida: 10 = ha teto, 0 = sem teto, 20 = outro hardware, 1 = erro
  sudo gpu-unlock.py --aplicar  sobe o teto ate o maximo que a propria GPU declara (RP0)

Instalacao permanente (boot + suspensao): arch/install/10-gpu-clock.sh
"""
import ctypes, glob, mmap, os, struct, sys

LIMITS, CAP, UNIT = 0x5994, 0x5998, 50

def die(m): sys.exit("ABORTADO, nada foi escrito: " + m)
def rd(p):
    try: return open(p).read().strip()
    except OSError: return ""
def outro_hw(m): print("nao se aplica: " + m); sys.exit(20)

if os.geteuid(): die("rode com sudo")
if (rd("/sys/class/dmi/id/board_vendor"), rd("/sys/class/dmi/id/product_name")) != ("Avell", "A50i"):
    outro_hw("este ajuste so foi validado no Avell A50i")
if rd("/sys/bus/pci/devices/0000:00:02.0/device") != "0xa7a8": outro_hw("GPU Intel diferente da esperada (a7a8)")

with open("/sys/bus/pci/devices/0000:00:00.0/config", "rb") as f:
    f.seek(0x48); raw = struct.unpack("<Q", f.read(8))[0]
if not raw & 1: die("MCHBAR desabilitado")
base = raw & 0x3FFFFFE0000                      # bits 41:17
write = sys.argv[1:] == ["--aplicar"]

fd = os.open("/dev/mem", (os.O_RDWR if write else os.O_RDONLY) | os.O_SYNC)
page = base + (LIMITS & ~0xFFF)
try: m = mmap.mmap(fd, 4096, mmap.MAP_SHARED, mmap.PROT_READ | (mmap.PROT_WRITE if write else 0), offset=page)
except OSError as e: die(f"o kernel nao deixou mapear o registrador ({e})")
def r32(off):                                   # leitura/escrita alinhada de 32 bits
    if write: return ctypes.c_uint32.from_buffer(m, off & 0xFFF).value
    return memoryview(m).cast("I")[(off & 0xFFF) // 4]

lim, cap = r32(LIMITS), r32(CAP)
rp0, rpn = cap & 0xFF, cap >> 16 & 0xFF
print(f"MCHBAR=0x{base:X}  LIMITS=0x{lim:08X}  CAP=0x{cap:08X}")
print(f"teto do firmware: {(lim & 0xFF) * UNIT} MHz   maximo da GPU: {rp0 * UNIT} MHz")

# confere se estamos mesmo lendo o registrador certo: tem de bater com o que o i915 conhece
gt = glob.glob("/sys/bus/pci/devices/0000:00:02.0/drm/card*/gt/gt0")
if not gt: die("i915 ainda nao carregou")
gt = gt[0]
want = (int(rd(gt + "/rps_RP0_freq_mhz")), int(rd(gt + "/rps_RPn_freq_mhz")))
if (rp0 * UNIT, rpn * UNIT) != want: die(f"CAP {rp0*UNIT}/{rpn*UNIT} nao bate com o driver {want}")
capped = 0 < (lim & 0xFF) < rp0
if sys.argv[1:] == ["--checar"]: sys.exit(10 if capped else 0)
if not write: sys.exit(0)
if not capped: print("sem teto a remover; nada escrito"); sys.exit(0)

ctypes.c_uint32.from_buffer(m, LIMITS & 0xFFF).value = (lim & 0xFFFFFF00) | rp0
now = r32(LIMITS)
print(f"depois: LIMITS=0x{now:08X}  teto {(now & 0xFF) * UNIT} MHz ->", "OK" if now & 0xFF == rp0 else "o firmware recusou")
sys.exit(0 if now & 0xFF == rp0 else 1)
