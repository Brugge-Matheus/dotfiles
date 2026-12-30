#!/usr/bin/env bash
# =====================================================================
#  Orquestrador do setup Arch + Hyprland (parte de USUARIO, sem sudo)
#  Rodar com: bash arch/install.sh
#
#  Faz (idempotente):
#   - Cria symlinks das configs do desktop (~/.config/...)
#   - Ativa servicos de usuario (PipeWire)
#
#  A parte de SISTEMA (drivers, pacotes) fica em arch/install/*.sh e
#  precisa de sudo. Veja arch/README.md para a ordem das fases.
# =====================================================================
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

log_info() { printf "\033[1;34m[INFO]\033[0m  %s\n" "$1"; }
log_ok()   { printf "\033[1;32m[OK]\033[0m    %s\n" "$1"; }
log_warn() { printf "\033[1;33m[WARN]\033[0m  %s\n" "$1"; }
log_err()  { printf "\033[1;31m[ERROR]\033[0m %s\n" "$1"; }

if [ "$(id -u)" -eq 0 ]; then
  log_err "NAO rode como root. Este script e de usuario: bash arch/install.sh"
  exit 1
fi

# --- symlink seguro (com backup), mesma logica do setup.sh do repo ---
safe_link() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { log_err "Origem nao existe: $src"; return 1; }
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    [ "$(readlink "$dst")" = "$src" ] && { log_ok "Link ja correto: $dst"; return 0; }
    rm "$dst"
  elif [ -e "$dst" ]; then
    log_warn "Backup: $dst -> ${dst}.bak"; mv "$dst" "${dst}.bak"
  fi
  ln -sf "$src" "$dst" && log_ok "Linked: $dst -> $src"
}

# ---------------------------------------------------------------------
# 0. Pacotes do AUR (via yay, se presente)
# ---------------------------------------------------------------------
if command -v yay >/dev/null 2>&1; then
  for f in "$DOTFILES_DIR"/arch/packages/*-aur.txt; do
    [ -f "$f" ] || continue
    mapfile -t AUR < <(grep -vE '^\s*#|^\s*$' "$f" | awk '{print $1}')
    [ "${#AUR[@]}" -eq 0 ] && continue
    log_info "Instalando ${#AUR[@]} pacote(s) do AUR: ${AUR[*]}"
    yay -S --needed --noconfirm "${AUR[@]}" || log_warn "Falha em algum pacote AUR"
  done
else
  log_warn "yay nao encontrado — instale-o (passo 3 do arch/README.md) e rode este script de novo"
fi

# ---------------------------------------------------------------------
# 1. Symlinks das configs do desktop
# ---------------------------------------------------------------------
log_info "Criando symlinks das configs do desktop..."
safe_link "$DOTFILES_DIR/zsh/.zprofile"      "$HOME/.zprofile"   # autostart do Hyprland no tty1
safe_link "$DOTFILES_DIR/xcompose/XCompose" "$HOME/.XCompose"   # acentos/cedilha
safe_link "$DOTFILES_DIR/hypr/hyprland.lua"  "$HOME/.config/hypr/hyprland.lua"
safe_link "$DOTFILES_DIR/hypr/hyprlock.conf" "$HOME/.config/hypr/hyprlock.conf"
safe_link "$DOTFILES_DIR/hypr/hypridle.conf" "$HOME/.config/hypr/hypridle.conf"
safe_link "$DOTFILES_DIR/hypr/scripts"       "$HOME/.config/hypr/scripts"   # lock.sh + hyprlock-media.sh (now playing)
safe_link "$DOTFILES_DIR/hypr/assets"        "$HOME/.config/hypr/assets"    # transparent.png (placeholder da capa no lockscreen)
safe_link "$DOTFILES_DIR/waybar"             "$HOME/.config/waybar"
safe_link "$DOTFILES_DIR/swaync"             "$HOME/.config/swaync"
safe_link "$DOTFILES_DIR/gsimplecal/config"  "$HOME/.config/gsimplecal/config"
safe_link "$DOTFILES_DIR/gtk-3.0/gtk.css"    "$HOME/.config/gtk-3.0/gtk.css"
safe_link "$DOTFILES_DIR/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
safe_link "$DOTFILES_DIR/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"
safe_link "$DOTFILES_DIR/gtk-4.0/gtk.css"      "$HOME/.config/gtk-4.0/gtk.css"      # tema Terminal Refinado (libadwaita)
mkdir -p "$HOME/.config/btop/themes"
safe_link "$DOTFILES_DIR/btop/themes/brugge.theme" "$HOME/.config/btop/themes/brugge.theme"  # tema do btop
mkdir -p "$HOME/.config/qt6ct/colors"
safe_link "$DOTFILES_DIR/qt6ct/colors/brugge.conf" "$HOME/.config/qt6ct/colors/brugge.conf"  # paleta Qt
safe_link "$DOTFILES_DIR/qt6ct/qt6ct.conf" "$HOME/.config/qt6ct/qt6ct.conf"
safe_link "$DOTFILES_DIR/fuzzel/powermenu.ini" "$HOME/.config/fuzzel/powermenu.ini"
safe_link "$DOTFILES_DIR/yazi"               "$HOME/.config/yazi"   # gerenciador de arquivos no terminal (yazi.toml/keymap/theme + scripts)
safe_link "$DOTFILES_DIR/rofi"               "$HOME/.config/rofi"   # launcher (config.rasi + temas de cor)
safe_link "$DOTFILES_DIR/mpv/mpv.conf"       "$HOME/.config/mpv/mpv.conf"     # player (hwdec VA-API + tema ayu)
safe_link "$DOTFILES_DIR/mpv/input.conf"     "$HOME/.config/mpv/input.conf"   # atalhos extras do mpv
safe_link "$DOTFILES_DIR/qimgv/theme.conf"   "$HOME/.config/qimgv/theme.conf" # visualizador de imagem: tema ayu (Custom)
safe_link "$DOTFILES_DIR/wireplumber/51-bluez-headset.conf" "$HOME/.config/wireplumber/wireplumber.conf.d/51-bluez-headset.conf" # BT: A2DP alta qualidade (AAC/SBC-XQ)
# qimgv.conf (settings + script GIMP no 'g') vai por COPIA, nao symlink: o qimgv
# usa QSettings e reescreve o arquivo -> um symlink poderia ser trocado por
# arquivo comum (write atomico). Copia so se ainda nao existir (nao pisa em ajustes locais).
if [ -f "$DOTFILES_DIR/qimgv/qimgv.conf" ] && [ ! -e "$HOME/.config/qimgv/qimgv.conf" ]; then
  mkdir -p "$HOME/.config/qimgv"
  cp "$DOTFILES_DIR/qimgv/qimgv.conf" "$HOME/.config/qimgv/qimgv.conf"
  log_ok "qimgv.conf aplicado (script GIMP no 'g' + settings)"
fi
# Unit que ativa o graphical-session.target (portais/polkit no Hyprland do TTY)
safe_link "$DOTFILES_DIR/systemd/user/tty-graphical-session.target" "$HOME/.config/systemd/user/tty-graphical-session.target"
safe_link "$DOTFILES_DIR/hypr/waybar-fullscreen.service" "$HOME/.config/systemd/user/waybar-fullscreen.service"  # daemon das barras (watchdog externo)
safe_link "$DOTFILES_DIR/hypr/waybar-ws-watch.service" "$HOME/.config/systemd/user/waybar-ws-watch.service"  # botoes de workspace
safe_link "$DOTFILES_DIR/hypr/wallpaper-watch.service" "$HOME/.config/systemd/user/wallpaper-watch.service"  # reaplica o wallpaper apos suspensao/monitores
safe_link "$DOTFILES_DIR/hypr/waybar-sni-watcher.service" "$HOME/.config/systemd/user/waybar-sni-watcher.service"  # watcher da bandeja (sobrevive aos relancamentos da waybar)
safe_link "$DOTFILES_DIR/hypr/hyprlock-cover.service" "$HOME/.config/systemd/user/hyprlock-cover.service"  # capa da musica na tela de bloqueio
mkdir -p "$HOME/.local/bin"
safe_link "$DOTFILES_DIR/hypr/scripts/hypr-restart.sh" "$HOME/.local/bin/hypr-restart"  # comando: hypr-restart

# Tema de icones (Papirus-Dark) p/ apps GTK4/walker via gsettings
gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true

# Ajustes minimalistas do Thunar (se instalado)
command -v thunar >/dev/null 2>&1 && bash "$DOTFILES_DIR/arch/scripts/thunar-minimal.sh" || true

# qimgv = app PADRAO de imagem (double-clique no Thunar abre nele). Nivel de
# usuario (~/.config/mimeapps.list). Cada mime como argumento LITERAL: no zsh
# uma variavel nao sofre word-split e o xdg-mime gravaria uma chave invalida.
if command -v qimgv >/dev/null 2>&1; then
  xdg-mime default qimgv.desktop \
    image/png image/jpeg image/gif image/webp image/bmp image/tiff \
    image/x-icon image/vnd.microsoft.icon image/svg+xml image/avif \
    image/heic image/jxl image/x-xpixmap image/x-portable-pixmap image/x-tga \
    2>/dev/null && log_ok "qimgv definido como visualizador de imagem padrao" \
    || log_warn "Falha ao definir o qimgv como padrao de imagem"
fi

# Wallpaper padrao (gera se nao existir)
if [ ! -f "$HOME/Pictures/Wallpapers/default.png" ]; then
  log_info "Gerando wallpaper padrao..."
  python3 "$DOTFILES_DIR/arch/scripts/gen-default-wallpaper.py" || log_warn "Falha ao gerar wallpaper"
fi

# user.js do Zen: liga aceleracao de video por HW (VA-API/iHD). O nome do perfil
# tem hash variavel, entao descobrimos o perfil "Default" em runtime e linkamos.
# So funciona se o Zen ja rodou uma vez (o perfil precisa existir).
ZEN_PROFILE="$(find "$HOME/.config/zen" -maxdepth 1 -type d -name '*Default*' 2>/dev/null | head -1 || true)"   # sem o || true, a pasta ausente abortaria o script (pipefail)
if [ -n "$ZEN_PROFILE" ]; then
  safe_link "$DOTFILES_DIR/zen/user.js" "$ZEN_PROFILE/user.js"
  log_ok "Zen VA-API user.js aplicado (reinicie o Zen p/ valer)"
else
  log_warn "Perfil do Zen nao encontrado — abra o Zen uma vez e rode este script de novo p/ o user.js (aceleracao de video)"
fi

# ---------------------------------------------------------------------
# 2. Servicos de usuario
# ---------------------------------------------------------------------
log_info "Ativando servicos de usuario do PipeWire..."
systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null \
  && log_ok "PipeWire ativo" \
  || log_warn "Falha ao ativar PipeWire (rode dentro de uma sessao de usuario)"

# As demais units sao iniciadas pelo autostart do hyprland.lua; esta precisa de enable
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable --now hyprlock-cover.service 2>/dev/null \
  && log_ok "Capa da musica na tela de bloqueio ativa" \
  || log_warn "Falha ao ativar o hyprlock-cover.service (rode dentro da sessao grafica)"

echo
log_ok "Setup de usuario concluido. Recarregue o Hyprland (SUPER+SHIFT+R quando configurado) ou relogue."
