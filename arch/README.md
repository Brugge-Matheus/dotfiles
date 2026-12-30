# 🐧 Arch Linux + Hyprland

Dotfiles de **instalação e configuração** do ambiente desktop: Arch Linux com Hyprland (Wayland), dark, minimalista e funcional — no estilo *omarchy*.

> A parte de **ambiente de dev** (zsh, nvim/LazyVim, tmux, starship) está na raiz do repo
> e é instalada pelo [`../setup.sh`](../setup.sh). Este módulo cobre o **desktop**.

---

## 🖥️ Máquina-alvo

| | |
|---|---|
| **Notebook** | Avell (`avell-brugge`) |
| **CPU** | Intel Core i5-13420H (Raptor Lake) |
| **GPU** | Híbrida **Optimus**: Intel UHD (iGPU) + **NVIDIA RTX 3050 6GB** (dGPU) |
| **Boot** | `limine` + **UKI** (`/boot/EFI/Linux/arch-linux.efi`). ⚠️ O cmdline que **vale** é o `cmdline:` do `/boot/limine/limine.conf` (o limine **sobrepõe** o embutido na UKI / `/etc/kernel/cmdline`) |
| **FS** | Btrfs (subvol `@`) sobre LVM |
| **Compositor** | Hyprland (config em **Lua**, `hyprland.lua` — formato v0.55+) |
| **Teclado** | US Internacional (acentos via dead keys) |

## ⚠️ Armadilha crítica — NVIDIA Optimus

O painel deste notebook é controlado pela **Intel**. **NÃO** coloque os módulos NVIDIA em
early-KMS no initramfs (`MODULES=(nvidia ...)`) nem use `fbdev=1` — isso causa **tela preta**
no boot. A config conhecida-boa (aplicada por `install/01-foundation.sh`):

- `/etc/mkinitcpio.conf` → `MODULES=()`
- `/etc/modprobe.d/nvidia.conf` → `options nvidia_drm modeset=1` (sem `fbdev=1`)
- Intel dirige a tela; NVIDIA fica para **offload**: `prime-run <app>`

## 🐌 Armadilha crítica — GPU Intel presa em 300 MHz

**Sintoma:** vídeo em tela cheia engasga ao mexer na outra tela, animações pesadas, notebook "arrastado"
mesmo com CPU, RAM e disco folgados.

**Causa:** o firmware do Avell A50i (base **Clevo**, BIOS `1.07.01TBN`) grava já no boot um teto de
**300 MHz** no registrador `RP_STATE_LIMITS` (MCHBAR+0x5994). Ele vale **acima** do driver: o i915 pede
1400 MHz e é ignorado. Não depende de suspensão, carregador, perfil de energia nem do Hyprland.

```bash
# Diagnóstico (sem sudo): OK ou PRESA. Histórico em ~/.cache/gpu-clock.log
~/.config/hypr/scripts/gpu-clock-check.sh

# Detecta e corrige (não instala nada se não houver o problema)
sudo bash arch/install/10-gpu-clock.sh

# Desfazer
sudo bash arch/install/10-gpu-clock.sh --remover
```

- **Resultado (26/12/2026):** 300 → **1400 MHz**; 60 quadros em 4K caíram de ~2700 ms para ~312 ms.
- **Como funciona:** `gpu-unlock.service` (root) remove o teto no boot e ao acordar. É só um **teto**: a GPU
  continua baixando o clock quando ociosa e respeitando temperatura e energia. Não é overclock.
- **O serviço usa uma cópia** em `/usr/local/sbin/gpu-unlock`: ao editar `hypr/scripts/gpu-unlock.py`,
  rode a fase 10 de novo.
- **Só age no A50i** com a GPU `a7a8`; em outro hardware sai sem fazer nada.
- **Pegadinha:** `rps_cur_freq_mhz` é o clock **pedido**; o real é o `rps_act_freq_mhz` (ambos em
  `/sys/class/drm/card*/gt/gt0/`).
- Voltou a engasgar? Rode o diagnóstico e veja `journalctl -b -u gpu-unlock.service`.
- Ideia original: [Clevo-iGPU-Unlock](https://github.com/Soralith/Clevo-iGPU-Unlock).

## 🗺️ Fases do setup

Cada fase de **sistema** é um script `install/NN-*.sh` (precisa de `sudo`) com sua lista
de pacotes em `packages/NN-*.txt`. A parte de **usuário** (symlinks, AUR, serviços) é o
`install.sh`.

| Script | Escopo | Status |
|---|---|---|
| `install/01-foundation.sh` | Drivers (NVIDIA offload + Intel VA-API), polkit, portal, áudio, base | ✅ |
| `install/02-visual.sh` | Rofi (launcher), Waybar, wallpaper (awww), hyprlock/hypridle, SwayNC | ✅ |
| `install/03-features.sh` | Screenshots (grim+slurp+satty), clipboard (cliphist) | ✅ |
| `install/04-apps.sh` | Zen, Thunar+yazi, Discord, Obsidian, Spotify, btop, pavucontrol | ✅ |
| `install/05-docker.sh` | Docker + Docker Compose (adiciona o usuário ao grupo) | ✅ |
| `install/06-boot-experience.sh` | quiet + Plymouth + autologin (tty1) → uwsm/Hyprland | ✅ |
| `install/07-settings.sh` | Dark mode (GTK/Qt), tema black, fontes | ✅ |
| `install/08-settings-apps.sh` | Apps de configuração (nwg-look, nwg-displays, blueman, etc.) | ✅ |
| `install/09-printing.sh` | Impressão (CUPS) + Xerox Phaser 3020 USB (driver AUR) | ✅ |
| `install/10-gpu-clock.sh` | **Detecta** a GPU Intel presa em 300 MHz pelo firmware (Avell A50i) e, só se houver o problema, instala a correção | ✅ |
| `install/switch-to-networkmanager.sh` | Migra rede para NetworkManager (backend iwd) | ✅ |
| `install.sh` (usuário) | AUR + symlinks das configs + serviços (PipeWire) | ✅ |
| `../keyd/install.sh` | Alt+Backspace apaga palavra em todo o sistema (opcional) | ✅ |
| `../setup.sh` | Ambiente dev: zsh + tmux + LazyVim + asdf | ✅ |

> **Tema:** "Terminal Refinado" (preto `#0b0b0c`, texto off-white, acento âmbar `#d6a84a`; ícones
> Papirus-Dark, fonte JetBrainsMono Nerd Font), também no *lockscreen*. Ver [`THEME.md`](THEME.md).

## 🚀 Como usar (numa máquina nova)

```bash
git clone https://github.com/Brugge-Matheus/dotfiles.git ~/dotfiles
cd ~/dotfiles

# 1) Fundação do sistema (precisa de sudo) — depois REINICIE
sudo bash arch/install/01-foundation.sh
sudo reboot   # NÃO edite a cmdline no menu do limine

# 2) Demais fases de sistema (sudo) — na ordem
sudo bash arch/install/02-visual.sh
sudo bash arch/install/03-features.sh
sudo bash arch/install/04-apps.sh
sudo bash arch/install/05-docker.sh
sudo bash arch/install/06-boot-experience.sh
sudo bash arch/install/07-settings.sh
sudo bash arch/install/08-settings-apps.sh
sudo bash arch/install/10-gpu-clock.sh               # só age se detectar a GPU presa em 300 MHz
sudo bash arch/install/switch-to-networkmanager.sh   # opcional: rede via NetworkManager

# 3) Configs de usuário (AUR + symlinks + serviços) — SEM sudo
#    Os pacotes do AUR precisam do yay (não vem no Arch):
sudo pacman -S --needed base-devel git
git clone https://aur.archlinux.org/yay-bin.git /tmp/yay-bin && (cd /tmp/yay-bin && makepkg -si)
bash arch/install.sh

# Opcionais
sudo bash arch/install/09-printing.sh                # impressora Xerox (depois do passo 3: o driver é do AUR)
sudo bash keyd/install.sh                            # Alt+Backspace apaga palavra em todo o sistema

# 4) Ambiente dev (opcional) — SEM sudo
bash setup.sh

# 5) Reinicie: o autologin no tty1 inicia o Hyprland via uwsm
sudo reboot
```

## 📁 Estrutura

```
arch/
├── README.md                  # este arquivo
├── KEYBINDS.md                # todos os atalhos do Hyprland
├── ROFI.md                    # launcher rofi: tema + extensoes (calc, tradutor, clipboard, files, mixer)
├── YAZI.md                    # yazi (gerenciador de arquivos no terminal): teclas e scripts
├── install.sh                 # orquestrador de usuário (AUR + symlinks + serviços)
├── install/
│   ├── 01-foundation.sh       # drivers + NVIDIA offload + initramfs (sudo)
│   ├── 02-visual.sh           # rofi, waybar, wallpaper, lock/idle, swaync
│   ├── 03-features.sh         # screenshots, clipboard
│   ├── 04-apps.sh             # navegador, file manager, apps do dia a dia
│   ├── 05-docker.sh           # docker + compose
│   ├── 06-boot-experience.sh  # quiet + plymouth + autologin
│   ├── 07-settings.sh         # dark mode, tema, fontes
│   ├── 08-settings-apps.sh    # apps de configuração
│   ├── 09-printing.sh         # impressão (CUPS)
│   ├── 10-gpu-clock.sh        # GPU presa em 300 MHz: detecta e corrige
│   └── switch-to-networkmanager.sh
├── packages/                  # uma lista NN-*.txt (e NN-*-aur.txt) por fase
└── scripts/                   # gen-default-wallpaper.py, gen-brugge-wallpaper.py, thunar-minimal.sh

hypr/   → hyprland.lua, hyprlock.conf, hypridle.conf  (symlinks p/ ~/.config/hypr/)
          scripts/: lock.sh · resume-log.sh · video-reset.sh · suspend-stats.py  (ver Suspend/idle) · gpu-unlock.py · gpu-clock-check.sh  (ver GPU presa em 300 MHz) · monitors-mirror.sh (SUPER+SHIFT+M)
          *.service: waybar-fullscreen · waybar-ws-watch · waybar-sni-watcher · wallpaper-watch · hyprlock-cover  (systemd --user) · gpu-unlock  (systemd do sistema)
yazi/   → yazi.toml, keymap.toml, theme.toml, scripts/   (symlink p/ ~/.config/yazi/ — ver YAZI.md)
clangd/ → config.yaml  (C23 por padrão nos .c; symlink p/ ~/.config/clangd/)
waybar/ → config.jsonc, style.css, scripts/           (uma instância por monitor)
rofi/   → config.rasi, colors-*.rasi, scripts/        (launcher + extensões — ver ROFI.md)
```

## 🔧 Comandos úteis

```bash
# Validar o config do Hyprland sem iniciar a sessão
Hyprland --verify-config

# Rodar um app na GPU NVIDIA (offload)
prime-run <app>

# Conferir a GPU dedicada
nvidia-smi
```

## 🌐 Rede

Migrado para **NetworkManager** com backend **iwd** (reaproveita o WiFi/credenciais do iwd).
Migração feita por `install/switch-to-networkmanager.sh`. A Waybar mostra o WiFi e
abre `nmtui` ao clicar. `systemd-networkd` foi desativado.

## 📌 Notas

- **Terminal:** ghostty · **File manager:** Thunar (GUI) + yazi (terminal) · **Navegador:** Zen
  · **Launcher:** rofi (`SUPER+Espaço`, tema black em `rofi/config.rasi`).
- **Login:** autologin no tty1 → `.zprofile` → `uwsm start hyprland.desktop`. A sessão
  **trava no boot** via `hypr/scripts/lock.sh` (guard resiliente: relança o `hyprlock` se
  ele morrer sem desbloquear), funcionando como tela de login. O mesmo `hyprlock` cobre
  idle/suspensão/bloqueio manual (`SUPER+L`).
- **Suspend/idle:** serviços `nvidia-suspend/resume/hibernate` (em `01-foundation.sh`) +
  `i915.enable_psr=0` na cmdline (em `06-boot-experience.sh`) evitam **tela preta ao acordar**.
  O PSR (Panel Self Refresh) do i915 causava tela-preta **intermitente** no resume de suspend
  longo (o painel Intel — `card1-eDP-1`, driver **i915** — não refazia o link training);
  desligá-lo resolveu. ⚠️ **Pegadinha:** o flag só vale se estiver no `cmdline:` do
  `/boot/limine/limine.conf` (não basta o `/etc/kernel/cmdline`). Se editar o cmdline à mão,
  edite a **1ª** entrada do `limine.conf` (a 2ª é a de resgate) e **reinicie**. O
  `06-boot-experience.sh` já sincroniza isso (passo 2b); rode-o de novo se o cmdline divergir.
  A NVIDIA já preserva a VRAM (`PreserveVideoMemoryAllocations`, serviços `nvidia-*`) — não é
  ela a causa. O `hypridle` faz
  dim → lock; **não** faz `dpms off` com a sessão travada (o hyprlock não lida com o display
  sumindo — issue hyprwm/hyprlock#953).
  - **Estado atual (medido em 20/11/2026, journal de 121 boots / 338 suspensões):** a tela
    preta ao acordar **ainda acontece em ≈ 9% dos ciclos** (32 falhas) — o `enable_psr=0`
    ajudou pouco (≈ 14% → 8,8%, mas só 43 ciclos antes dele) e **não resolveu**. Em todas as
    falhas o kernel, a rede e o logind acordaram (o desligamento pelo botão curto foi *limpo*):
    é a **saída de vídeo** que não volta. Padrão: quase só depois de **mais de ~10 min de sono**
    (0/37 entre 1–10 min; ≈ 17% de 10 min em diante) e mais com a **tampa** (14,7% ao abrir a
    tampa vs 5–7% por tecla). **Causa raiz não provada.** Hipóteses: estados profundos do
    display Intel, re-modeset do HDMI no resume, NVIDIA em D3cold (menos provável).
  - **Pegadinhas já corrigidas:** `hl.dsp.dpms("on")` (string) **alterna** as telas em vez de ligar — causava piscar/tela preta; use `hl.dsp.dpms({ action = "enable" })` (resume-log.sh, video-reset.sh, `after_sleep_cmd`). E `misc.allow_session_lock_restore = true` deixa um novo hyprlock reassumir a trava se o anterior morrer (o HDMI sumindo no resume derrubava clientes por erro de protocolo 71).
  - **Restrição:** manter o sono profundo (S3) com o **mínimo de bateria** — não adotar
    `mem_sleep_default=s2idle`, `i915.enable_dc=0` nem desligar o D3cold como "correção".
  - **Quando acontecer (tela preta com a máquina viva):** espere ~15 s, tente
    **`SUPER+CTRL+ALT+R`** (reset de vídeo, `hypr/scripts/video-reset.sh`; funciona na tela de
    bloqueio). Se não resolver: **Ctrl+Alt+F3 → Ctrl+Alt+F1**, ou fechar e abrir a tampa, ou
    digitar a senha às cegas. Só então o **botão de energia em clique CURTO** (nunca segurar:
    o desligamento limpo preserva o journal). Anote qual passo funcionou.
  - **Ferramentas (em `hypr/scripts/`):**
    - `resume-log.sh` — chamado pelo `hypridle` (`after_sleep_cmd`); grava em
      `~/.cache/resume-log/resume.log`, em +0/2/5/12 s após acordar: duração do sono, tampa,
      estado dos conectores DRM, `dpms` dos monitores, `hyprlock` e avisos do kernel; e religa
      saídas que sigam apagadas (sem piscar se estiver tudo ligado).
    - `video-reset.sh` — o atalho `SUPER+CTRL+ALT+R` (log no mesmo arquivo). Não faz `dpms off`
      (hyprlock#953).
    - `suspend-stats.py` — taxa de falha por duração do sono / tampa a partir do journal
      (~10 s). `suspend-stats.py --desde AAAA-MM-DD` compara *antes × depois* de uma mudança
      (com ≈ 17% de falha em sonos longos, 20 sonos longos sem nenhuma falha já é evidência
      forte de melhora).
  - Depois de uma falha: `tail -n 60 ~/.cache/resume-log/resume.log` e `journalctl -b -1`.
- **Vídeo por hardware (VA-API):** a **iGPU Intel** (que dirige a tela) decodifica VP9/AV1/H264
  em hardware → YouTube 1440p sem travar e sem torrar a CPU. `intel-media-driver` (iHD) é
  instalado no `01-foundation.sh`; o `install.sh` linka `zen/user.js` no perfil do Zen para
  ligar o decode acelerado. Conferir: `vainfo` (perfis de decode) e `intel_gpu_top` (engine
  `Video` subindo com um vídeo rodando). Em Optimus o decode vai pela Intel de propósito
  (a NVIDIA fica só para offload de render/compute via `prime-run`).
- **Players de vídeo:** **mpv** (padrão do dia a dia — minimalista, `hwdec=auto-safe` usa a
  VA-API acima, tema ayu, config em `mpv/mpv.conf` + `mpv/input.conf`) e **vlc** (o "canivete":
  abre tudo, converte, grava, filtros, streams). `yt-dlp` deixa o mpv tocar links direto
  (`mpv <url>`, limitado a 1440p no `ytdl-format`). Pacotes em `packages/02-visual.txt`.
  No mpv: `i` mostra stats (confirma `hwdec: vaapi`), `S` tira print do frame limpo.
- **Imagem:** **qimgv** (AUR) — visualizador rápido, é o **padrão** de imagem (definido por
  `xdg-mime` no `install.sh`, então o Thunar abre nele). Tema ayu em `qimgv/theme.conf`
  (symlink; só persiste com o tema em **Custom** nas Settings — em preset o qimgv sobrescreve
  o arquivo). Edição leve embutida: `X` crop · `R` resize · `Ctrl+R`/`Ctrl+L` girar · `H`/`V`
  flip. **`G` abre a imagem no GIMP** (script `gimp %file%`, ver `[Scripts]`/`[Controls]` no
  `qimgv/qimgv.conf` — versionado por **cópia**, não symlink, pois o qimgv reescreve via
  QSettings). Editor pesado = **gimp** (`packages/02-visual.txt`).

## 🖼️ Wallpaper (awww) e monitores

- **`SUPER + W`** troca o wallpaper (por monitor); o `awww` guarda o último por saída e `wallpaper-restore.sh` o restaura no login.
- **`wallpaper-watch.service`** (`waybar/scripts/wallpaper-watch.sh`, iniciado no autostart; log em `~/.cache/wallpaper-watch.log`):
  depois de **suspender**, **plugar/tirar o HDMI**, **recarregar a config** ou **mexer no nwg-displays**, o `awww-daemon` pode ficar vivo
  mas com a camada de um monitor ausente ou em **alpha 0** (aparece o wallpaper padrão do Hyprland). O serviço reaplica o wallpaper
  (`wallpaper-restore.sh --fresh` = reinicia o daemon) 5 s e 12 s depois do último evento, e confere a cada 3 s se todo monitor ativo tem a
  camada com alpha 1 (duas falhas seguidas → restaura). À mão: `~/.config/waybar/scripts/wallpaper-restore.sh --fresh`.
- Uma `hl.layer_rule` (`awww-no-anim`) desliga a animação de camada do daemon; sozinha ela **não** basta, o vigia é a correção de fato.
- **Espelhar:** `SUPER + SHIFT + M` (`hypr/scripts/monitors-mirror.sh`) espelha o `eDP-1` no `HDMI-A-1` sem gravar arquivos (vale até o próximo
  `hyprctl reload`/login; `SUPER+SHIFT+R` desfaz). ⚠️ **Não use a opção "Mirror" do nwg-displays**: ele grava `mirror` no `monitors.lua` e não desenha
  o monitor espelhado no canvas, então você perde o acesso a ele para desfazer (recuperação: `hyprctl reload` com o `monitors.lua` sem `mirror`).

## 📊 Waybar — funcionalidades

Uma instância **por monitor** (daemon `waybar/scripts/waybar-fullscreen.sh`: auto-hide em
fullscreen + revelar-ao-hover, por monitor). ⚠️ **Não recarregue com `SIGUSR2`** (crasha);
para aplicar mudanças, reinicie esse daemon.

**Bandeja (tray):** o `StatusNotifierWatcher` roda num serviço próprio (`waybar-sni-watcher.service`, `waybar/scripts/sni-watcher.py`),
independente da waybar. Antes ele morava na primeira waybar; quando ela era relançada (ex.: HDMI religado ao acordar) a lista de
ícones sumia e apps como o Discord só voltavam reiniciando. Agora as waybars são só "hosts" e os ícones sobrevivem aos relançamentos.

**Menus abertos pela barra em fullscreen:** a barra só aparece ao **encostar no topo** (≤2 px). Um clique perto dela com a barra escondida **não** a abre. Quando você a revela e clica nela, ela fica **fixa** enquanto um menu dela estiver aberto (botão direito
num app da bandeja como Discord, sliders de brilho/volume, menus fuzzel/rofi, central de notificações). Ela solta
quando o menu fecha: **Esc**, ou clique fora da barra. Como o menu da bandeja (GTK) não aparece em `hyprctl layers`,
o daemon usa binds não-consumidores de clique/`Esc` em `hypr/hyprland.lua` (tocam `$XDG_RUNTIME_DIR/waybar/click|esc`);
sliders e menus de launcher são detectados pela layer-surface (`MENU_LAYERS` no daemon).

- **Workspaces (`custom/ws1..10`):** botões dinâmicos (só ocupados + o ativo). Reconstruídos
  como módulos custom porque o clique do módulo nativo `hyprland/workspaces` **quebra** na
  config Lua do Hyprland 0.55+ (manda `dispatch workspace N` por IPC, que o interpretador
  Lua rejeita — bug upstream waybar#5008/#5035). O clique chama `ws-focus.sh` →
  `hl.dsp.focus({workspace=N})` (troca) **+ leva o cursor** para a janela focada. Atualização
  instantânea via `ws-watch.sh` (escuta o socket2 e sinaliza `SIGRTMIN+9`).
- **Taskbar (`wlr/taskbar`):** uma caixa por janela aberta (ícone do app); clique foca a
  janela, botão do meio fecha.
- **Bateria (`custom/battery`):** tooltip com %, perfil de energia (power-profiles-daemon via
  D-Bus) e tempo restante (upower); clique abre o menu de perfis.
- **Settings (`SUPER + ,`):** menu fuzzel com troca de **layout de teclado** e **menu Wi-Fi**
  (nmcli) embutidos — ver [`KEYBINDS.md`](KEYBINDS.md).
