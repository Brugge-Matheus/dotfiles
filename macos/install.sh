#!/usr/bin/env bash
# Desktop do Mac (OmniWM + barra + atalhos). O setup.sh chama este script so no macOS; tambem roda sozinho.
#
#   ./macos/install.sh                 instala o que falta, atualiza o que esta antigo e aplica a configuracao
#   ./macos/install.sh --only-config   so links, fontes e inicio no login (nao instala nem abre nada)
#
# Idempotente: so mexe no que esta diferente, entao pode rodar quantas vezes quiser. Nao usa sudo e vale apenas
# para o usuario atual. Documentacao: macos/README.md

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OMNIWM_SRC="$DOTFILES_DIR/omniwm"
OMNIWM_DST="$HOME/.config/omniwm"
AGENT="com.dotfiles.omniwm.plist"
CHANGED=0
FAILED=0
ONLY_CONFIG=false
export HOMEBREW_NO_AUTOREMOVE=1   # sem isto o brew pode remover libs usadas pelo PHP/Ruby do asdf (ver zsh/.zshrc)

log_info() { printf "\033[1;34m[INFO]\033[0m  %s\n" "$1"; }
log_ok()   { printf "\033[1;32m[OK]\033[0m    %s\n" "$1"; }
log_warn() { printf "\033[1;33m[WARN]\033[0m  %s\n" "$1"; }
changed()  { CHANGED=$((CHANGED + 1)); log_ok "$1"; }
fail()     { FAILED=$((FAILED + 1)); printf "\033[1;31m[ERROR]\033[0m %s\n" "$1"; }

[ "$(uname -s)" = "Darwin" ] || { log_info "Não é macOS: nada a fazer."; exit 0; }
case "${1:-}" in
  "") ;;
  --only-config) ONLY_CONFIG=true ;;
  *) sed -n '2,9p' "$0"; exit 2 ;;
esac

# install_app <nome> <cask> [pasta]: nao faz nada se o app ja existir em /Applications ou ~/Applications
install_app() {
  local name="$1" cask="$2" dir="${3:-/Applications}"
  if [ -d "/Applications/$name.app" ] || [ -d "$HOME/Applications/$name.app" ]; then
    log_ok "$name já instalado."
  elif ! command -v brew &>/dev/null; then
    fail "Homebrew não encontrado — rode o setup.sh antes."
  elif brew install --cask --appdir="$dir" "$cask"; then
    changed "$name instalado em $dir."
  else
    fail "Falha ao instalar $name."
  fi
}

# update <nome> <pacote> [opcoes do brew]: so o que foi instalado pelo Homebrew e tem versao nova
update() {
  local name="$1" pkg="$2"; shift 2
  command -v brew &>/dev/null && brew list "$@" "$pkg" &>/dev/null || return 1
  [ -n "$(brew outdated --quiet "$@" --greedy "$pkg" 2>/dev/null)" ] || { log_ok "$name já na versão mais recente."; return 1; }
  log_info "Atualizando $name..."
  if [ "$pkg" = "omniwm" ]; then set -- "$@" --appdir="$HOME/Applications"; fi
  if brew upgrade "$@" "$pkg"; then changed "$name atualizado."; else fail "Falha ao atualizar $name."; return 1; fi
}

# link <origem> <destino>: um arquivo comum no destino vira .bak com data, nunca e apagado
link() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { fail "Origem não encontrada: $src"; return; }
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    log_ok "Link já correto: $dst"
    return
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    rm "$dst"
  elif [ -e "$dst" ]; then
    local backup
    backup="$dst.$(date +%Y%m%d-%H%M%S).bak"
    mv "$dst" "$backup" || { fail "Não consegui guardar $dst"; return; }
    log_warn "Backup: $backup"
  fi
  if ln -s "$src" "$dst"; then changed "Link criado: $dst"; else fail "Falha no link: $dst"; fi
}

# copy <origem> <destino>: so copia se o conteudo for diferente
copy() {
  local src="$1" dst="$2"
  if cmp -s "$src" "$dst"; then
    log_ok "Já atualizado: $dst"
  elif mkdir -p "$(dirname "$dst")" && cp "$src" "$dst"; then
    changed "Copiado: $dst"
  else
    fail "Falha ao copiar: $dst"
  fi
}

# ---------------------------------------------------------------------------
# Apps
# ---------------------------------------------------------------------------
if ! $ONLY_CONFIG; then
  command -v brew &>/dev/null && { brew update --quiet || log_warn "Não consegui consultar versões novas (sem internet?)."; }
  install_app OmniWM  omniwm  "$HOME/Applications"   # ~/Applications: nao aparece para os outros usuarios do Mac
  install_app Ghostty ghostty
  for tool in btop:btop qalc:libqalculate; do          # comando:pacote (qalc = motor da calculadora do launcher)
    if command -v "${tool%%:*}" &>/dev/null; then
      log_ok "${tool%%:*} já instalado."
    elif command -v brew &>/dev/null && brew install "${tool##*:}"; then
      changed "${tool%%:*} instalado."
    else
      fail "Falha ao instalar ${tool%%:*}."
    fi
  done
  if [ ! -f "$HOME/Library/Fonts/JetBrainsMonoNerdFont-Regular.ttf" ] && command -v brew &>/dev/null; then
    brew install --cask font-jetbrains-mono-nerd-font && changed "Fonte JetBrainsMono Nerd Font instalada."
  fi
fi

# Versoes novas. O Ghostty fica de fora: ele se atualiza sozinho.
if ! $ONLY_CONFIG; then
  update btop btop --formula
  if update OmniWM omniwm --cask && pgrep -xq OmniWM; then
    osascript -e 'quit app id "com.barut.OmniWM"' && sleep 3   # reaberto no fim, ja na versao nova
  fi
fi

# ---------------------------------------------------------------------------
# Configuracao. Links por arquivo, nao da pasta: o OmniWM grava outras coisas em ~/.config/omniwm
# ---------------------------------------------------------------------------
for item in settings.luau init.luau shell/shell.luau shell/terminal; do
  link "$OMNIWM_SRC/$item" "$OMNIWM_DST/$item"
done

# launcher (as abas do rofi): chamado pelos atalhos do init.luau e pelo zsh/.zshrc
link "$DOTFILES_DIR/macos/launcher" "$OMNIWM_DST/launcher"

# btop: o btop.conf e do proprio programa (ele o regrava), entao so a linha do tema e ajustada, e so se ela nao apontar
# para um tema existente (o caminho do Homebrew muda a cada versao). Um tema escolhido a mao e respeitado.
mkdir -p "$HOME/.config/btop/themes"
link "$DOTFILES_DIR/btop/themes/brugge.theme" "$HOME/.config/btop/themes/brugge.theme"
BTOP_CONF="$HOME/.config/btop/btop.conf"
btop_theme="$(sed -n 's/^color_theme *= *"\(.*\)"/\1/p' "$BTOP_CONF" 2>/dev/null)"
case "$btop_theme" in
  ""|Default) btop_fix=1 ;;
  /*) [ -f "$btop_theme" ] && btop_fix=0 || btop_fix=1 ;;
  *) btop_fix=0 ;;
esac
if [ "$btop_fix" = 1 ]; then
  if grep -q '^color_theme' "$BTOP_CONF" 2>/dev/null; then
    sed -i '' 's/^color_theme.*/color_theme = "brugge"/' "$BTOP_CONF"
  else
    echo 'color_theme = "brugge"' >> "$BTOP_CONF"
  fi
  changed "Tema do btop: brugge"
fi

# App que abre uma janela nova do Ghostty, para o Raycast/Spotlight e a aba Apps. So e refeito se o script mudar: a cada
# versao o macOS pede de novo a permissao para controlar o Ghostty. A copia do script dentro do app serve para comparar.
NEW_SRC="$DOTFILES_DIR/macos/launcher/ghostty-nova-janela.applescript"
NEW_APP="$HOME/Applications/Ghostty Nova Janela.app"
GHOSTTY_ICON="/Applications/Ghostty.app/Contents/Resources/Ghostty.icns"
if cmp -s "$NEW_SRC" "$NEW_APP/Contents/Resources/fonte.applescript"; then
  log_ok "Já atualizado: $NEW_APP"
elif [ ! -d /Applications/Ghostty.app ]; then
  log_warn "Sem o Ghostty em /Applications: o app 'Ghostty Nova Janela' não foi criado."
else
  new_tmp="$(mktemp -d)"; new_build="$new_tmp/Ghostty Nova Janela.app"
  if osacompile -o "$new_build" "$NEW_SRC" &&
     { [ ! -f "$GHOSTTY_ICON" ] || cp "$GHOSTTY_ICON" "$new_build/Contents/Resources/applet.icns"; } &&
     rm -f "$new_build/Contents/Resources/Assets.car" &&
     { plutil -remove CFBundleIconName "$new_build/Contents/Info.plist" &>/dev/null || true; } &&
     plutil -replace CFBundleIdentifier -string com.dotfiles.ghostty-nova-janela "$new_build/Contents/Info.plist" &&
     plutil -replace LSUIElement -bool true "$new_build/Contents/Info.plist" &&
     cp "$NEW_SRC" "$new_build/Contents/Resources/fonte.applescript" &&
     codesign --force --sign - "$new_build" 2>/dev/null &&
     mkdir -p "$HOME/Applications" && rm -rf "$NEW_APP" && mv "$new_build" "$NEW_APP"; then
    changed "App criado: $NEW_APP"
  else
    fail "Falha ao criar: $NEW_APP"
  fi
  rm -rf "$new_tmp"
fi

# O Discord nao aceita menos de 940 pontos de largura (a tela tem 1512). Com outro minimo no settings.json ele aceita 800, que
# impoe sozinho ao rodar: quase meia tela (745). Ele regrava o arquivo enquanto esta aberto, entao so muda com ele fechado.
DISCORD_CONF="$HOME/Library/Application Support/discord/settings.json"
if [ -f "$DISCORD_CONF" ]; then
  if [ "$(/usr/bin/plutil -extract MIN_WIDTH raw "$DISCORD_CONF" 2>/dev/null)" = 400 ]; then
    log_ok "Discord já aceita a largura menor."
  elif pgrep -xq Discord; then
    log_warn "Encerre o Discord por completo e rode de novo, para ele aceitar uma largura menor."
  elif /usr/bin/python3 - "$DISCORD_CONF" <<'PY'
import json, os, sys
path = sys.argv[1]
with open(path) as f:
    conf = json.load(f)
conf.update(MIN_WIDTH=400, MIN_HEIGHT=300)
with open(path + ".tmp", "w") as f:
    json.dump(conf, f, indent=2)
os.replace(path + ".tmp", path)
PY
  then
    changed "Discord: largura mínima menor (800), para dividir quase ao meio."
  else
    fail "Falha ao ajustar: $DISCORD_CONF"
  fi
fi

# a barra so enxerga fontes que estejam na pasta dela
for weight in Regular SemiBold Bold; do
  font="$HOME/Library/Fonts/JetBrainsMonoNerdFont-$weight.ttf"
  if [ -f "$font" ]; then
    copy "$font" "$OMNIWM_DST/shell/fonts/$(basename "$font")"
  else
    fail "Fonte não encontrada: $font (sem ela a barra fica sem ícones)"
  fi
done

# abre no login, so para este usuario
copy "$DOTFILES_DIR/macos/$AGENT" "$HOME/Library/LaunchAgents/$AGENT"

# ---------------------------------------------------------------------------
# Conferencias: ajustes do sistema que atrapalham o OmniWM. So avisa, nao muda nada.
# ---------------------------------------------------------------------------
if [ "$(defaults read com.apple.spaces spans-displays 2>/dev/null)" = "1" ]; then
  log_warn "Ligue 'Os monitores têm Spaces separados' em Ajustes > Mesa e Dock (e entre de novo na sessão)."
fi
if [ "$(defaults read com.apple.WindowManager GloballyEnabled 2>/dev/null)" = "1" ]; then
  log_warn "Desligue o Organizador Visual (Stage Manager) em Ajustes > Mesa e Dock."
fi
monitor=0
while spaces="$(defaults export com.apple.spaces - 2>/dev/null |
  /usr/bin/plutil -extract "SpacesDisplayConfiguration.Management Data.Monitors.$monitor.Spaces" raw - 2>/dev/null)"; do
  if [ "$spaces" -gt 1 ] 2>/dev/null; then
    log_warn "Há $spaces mesas em um monitor: feche as extras no Mission Control (F3), senão a troca de workspace anima duas vezes."
  fi
  monitor=$((monitor + 1))
done

if ! $ONLY_CONFIG && [ -d "$HOME/Applications/OmniWM.app" ] && ! pgrep -xq OmniWM; then
  open -g "$HOME/Applications/OmniWM.app" && log_info "OmniWM aberto. Na primeira vez, siga 'Primeira vez' no macos/README.md."
fi

if [ "$FAILED" -gt 0 ]; then
  log_warn "Desktop do Mac: $CHANGED mudança(s), $FAILED erro(s)."
  exit 1
fi
if [ "$CHANGED" -eq 0 ]; then log_ok "Desktop do Mac: tudo já estava configurado."; else log_ok "Desktop do Mac: $CHANGED mudança(s)."; fi
