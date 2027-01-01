#!/usr/bin/env bash

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ERRORS=()
SETUP_STATE_FILE="$HOME/.dotfiles-setup-state"
LAST_UPDATE_FILE="$HOME/.dotfiles-last-update"
IS_FIRST_RUN=false

# ---------------------------------------------------------------------------
# Resolve o usuário e home real (funciona mesmo rodando com sudo)
# ---------------------------------------------------------------------------
if [ -n "$SUDO_USER" ]; then
  REAL_USER="$SUDO_USER"
  # getent não existe no macOS, usa dscl ou fallback
  if command -v getent &>/dev/null; then
    REAL_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
  elif command -v dscl &>/dev/null; then
    # macOS
    REAL_HOME="$(dscl . -read /Users/"$SUDO_USER" NFSHomeDirectory | awk '{print $2}')"
  else
    # Fallback
    REAL_HOME="/home/$SUDO_USER"
  fi
else
  REAL_USER="$(whoami)"
  REAL_HOME="$HOME"
fi

export HOME="$REAL_HOME"

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------
log_info() { printf "\033[1;34m[INFO]\033[0m  %s\n" "$1"; }
log_ok()   { printf "\033[1;32m[OK]\033[0m    %s\n" "$1"; }
log_warn() { printf "\033[1;33m[WARN]\033[0m  %s\n" "$1"; }
log_err()  { printf "\033[1;31m[ERROR]\033[0m %s\n" "$1"; }

# ---------------------------------------------------------------------------
# Idempotência — Detectar e rastrear estado
# ---------------------------------------------------------------------------
detect_first_run() {
  if [ ! -f "$SETUP_STATE_FILE" ]; then
    IS_FIRST_RUN=true
    log_info "🆕 Primeira execução do setup detectada"
  else
    IS_FIRST_RUN=false
    LAST_RUN=$(cat "$SETUP_STATE_FILE" 2>/dev/null || echo "unknown")
    log_info "🔄 Re-execução detectada (último: $LAST_RUN)"
  fi
}

update_state_file() {
  echo "$(date '+%Y-%m-%d %H:%M:%S')" > "$SETUP_STATE_FILE"
}

git_pull_if_dirty() {
  local repo_path="$1"
  local name="$2"

  if [ ! -d "$repo_path/.git" ]; then
    return 0
  fi

  cd "$repo_path" || return 1

  # Verificar se há mudanças não commitadas
  if ! git diff --quiet 2>/dev/null; then
    log_warn "[$name] Mudanças locais detectadas — pulando git pull"
    return 1
  fi

  # Compara hash local vs remote para detectar updates
  git fetch origin 2>/dev/null
  local local_hash remote_hash
  local_hash="$(git rev-parse HEAD 2>/dev/null)"
  remote_hash="$(git rev-parse @{u} 2>/dev/null)"
  if [ "$local_hash" != "$remote_hash" ]; then
    log_info "[$name] Atualizando repositório..."
    git pull --ff-only 2>/dev/null && log_ok "[$name] Repositório atualizado" || \
      log_warn "[$name] Falha ao atualizar — pode ter conflitos"
  fi
}

# ---------------------------------------------------------------------------
# Git pull do dotfiles no início (buscar atualizações)
# ---------------------------------------------------------------------------
log_info "📥 Sincronizando dotfiles do repositório..."
cd "$DOTFILES_DIR" || exit 1

if [ -d .git ]; then
  if ! git diff --quiet 2>/dev/null; then
    log_warn "Mudanças locais em dotfiles — pulando git pull"
  else
    git fetch origin 2>/dev/null
    LOCAL_HASH="$(git rev-parse HEAD 2>/dev/null)"
    REMOTE_HASH="$(git rev-parse @{u} 2>/dev/null)"
    if [ "$LOCAL_HASH" != "$REMOTE_HASH" ]; then
      log_info "Atualizações disponíveis — fazendo pull..."
      git pull --ff-only 2>/dev/null && log_ok "dotfiles sincronizados!" || \
        log_warn "Falha ao sincronizar dotfiles — verifique conflitos manualmente"
    else
      log_ok "dotfiles já estão atualizados"
    fi
  fi
else
  log_warn "dotfiles não é um repositório git — pulando sincronização"
fi

# Detectar se é primeira execução
detect_first_run

log_info "Usuário: $REAL_USER | Home: $REAL_HOME"

# ---------------------------------------------------------------------------
# Detect OS
# ---------------------------------------------------------------------------
OS=""
DISTRO=""

case "$(uname -s)" in
Linux)
  OS="linux"
  if [ -f /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    DISTRO="$ID"
  fi
  ;;
Darwin)
  OS="macos"
  ;;
*)
  log_err "Sistema operacional não suportado: $(uname -s)"
  log_err "Este script suporta apenas macOS e Linux."
  exit 1
  ;;
esac

log_info "Sistema detectado: $OS ${DISTRO:+($DISTRO)}"

# ---------------------------------------------------------------------------
# macOS — Homebrew
# ---------------------------------------------------------------------------
install_macos_deps() {
  # Xcode CLT — necessário para gcc/make/treesitter e compilar gems/extensões
  if ! xcode-select -p &>/dev/null; then
    log_info "Instalando Xcode Command Line Tools (necessário para gcc/make)..."
    xcode-select --install || log_warn "Instale o Xcode CLT manualmente: xcode-select --install"
  else
    log_ok "Xcode CLT já instalado."
  fi

  log_info "Verificando Homebrew..."
  if ! command -v brew &>/dev/null; then
    log_info "Instalando Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null ||
      eval "$(/usr/local/bin/brew shellenv)" 2>/dev/null
  else
    log_ok "Homebrew já instalado. Atualizando..."
    brew update
  fi

  log_info "Instalando pacotes via Homebrew..."
  BREW_PACKAGES=(
    zsh tmux neovim starship fzf ripgrep
    coreutils gnu-sed gawk tree wget curl git
    lazygit fd bat asdf go
    gcc make
    arduino-cli picocom
    gh htop tree-sitter-cli    # tree-sitter: compila os parsers do nvim
    pandoc jq translate-shell  # nvim: documentacao offline (<leader>cK) e traducao (<leader>tp)
    yazi sevenzip btop
  )

  for pkg in "${BREW_PACKAGES[@]}"; do
    if brew list "$pkg" &>/dev/null; then
      log_ok "$pkg já instalado."
    else
      log_info "Instalando $pkg..."
      brew install "$pkg"
    fi
  done

  # Terminal (o app pode ter vindo do .dmg oficial: so instala se nao existir)
  if [ -d /Applications/Ghostty.app ]; then
    log_ok "Ghostty já instalado."
  else
    log_info "Instalando Ghostty..."
    brew install --cask ghostty || log_warn "Falha ao instalar o Ghostty"
  fi

  # Repeticao de tecla (hjkl segurado): equivale ao repeat_rate/repeat_delay do hypr/hyprland.lua.
  # Unidade de ~16,7 ms: 1 = 60/s (o passo seguinte, 2, ja cai para 30/s) e 15 = 250 ms ate comecar.
  log_info "Ajustando a repetição de tecla..."
  defaults write -g KeyRepeat -int 1
  defaults write -g InitialKeyRepeat -int 15
  # aplica ja; sem isto so valeria no proximo login
  hidutil property --set '{"HIDKeyRepeat":16666667,"HIDInitialKeyRepeat":250000000}' &>/dev/null || true

  # Rosetta 2: o avr-gcc do core arduino:avr (Uno/Nano) só existe em x86_64 no macOS.
  # O ESP32 tem toolchain arm64 nativa e não precisa disso.
  if [ "$(uname -m)" = "arm64" ] && ! /usr/bin/pgrep -q oahd 2>/dev/null; then
    log_info "Instalando Rosetta 2 (necessário p/ avr-gcc do Arduino Uno)..."
    softwareupdate --install-rosetta --agree-to-license ||
      log_warn "Rosetta não instalado — Uno/AVR não vai compilar. Rode: softwareupdate --install-rosetta"
  fi

  # Cores do Arduino (centenas de MB — baixa só se ainda não existirem)
  if command -v arduino-cli &>/dev/null; then
    arduino-cli config init 2>/dev/null || true
    arduino-cli core update-index || log_warn "Falha ao atualizar índice do arduino-cli"
    for core in esp32:esp32 arduino:avr; do
      if arduino-cli core list 2>/dev/null | grep -q "^$core "; then
        log_ok "core $core já instalado."
      else
        log_info "Instalando core $core..."
        arduino-cli core install "$core" || log_warn "Falha ao instalar core $core (rode manualmente depois)"
      fi
    done
  fi

  # Fontes
  log_info "Instalando fontes..."
  FONTS=(
    font-jetbrains-mono
    font-jetbrains-mono-nerd-font
    font-fira-code
    font-fira-code-nerd-font
  )
  
  for font in "${FONTS[@]}"; do
    if brew list --cask "$font" &>/dev/null; then
      log_ok "$font já instalado."
    else
      log_info "Instalando $font..."
      brew install --cask "$font" || log_warn "Falha ao instalar $font"
    fi
  done
  
  # Dependências do PHP para macOS (necessárias para asdf compilar PHP)
  log_info "Instalando dependências do PHP para macOS..."
  PHP_DEPS=(
    bison re2c libiconv zlib libzip libxml2 
    icu4c krb5 oniguruma postgresql gmp 
    libsodium imagemagick freetype jpeg libpng webp
  )
  
  for dep in "${PHP_DEPS[@]}"; do
    if brew list "$dep" &>/dev/null; then
      log_ok "$dep já instalado."
    else
      log_info "Instalando $dep..."
      brew install "$dep" || log_warn "Falha ao instalar $dep"
    fi
  done
  
  log_ok "Dependências do PHP para macOS instaladas."
}

# ---------------------------------------------------------------------------
# Linux — detecta gerenciador de pacotes e instala dependências
# ---------------------------------------------------------------------------
install_linux_deps() {
  # Detectar gerenciador de pacotes
  if command -v apt-get &>/dev/null; then
    PKG_MANAGER="apt"
  elif command -v dnf &>/dev/null; then
    PKG_MANAGER="dnf"
  elif command -v pacman &>/dev/null; then
    PKG_MANAGER="pacman"
  elif command -v zypper &>/dev/null; then
    PKG_MANAGER="zypper"
  else
    log_err "Gerenciador de pacotes não suportado. Instale manualmente: zsh tmux git curl wget gcc make"
    ERRORS+=("Gerenciador de pacotes não detectado")
    PKG_MANAGER="unknown"
  fi
  log_info "Gerenciador de pacotes: $PKG_MANAGER"

  case "$PKG_MANAGER" in
  apt)
    log_info "Atualizando pacotes..."
    sudo apt-get update -y || ERRORS+=("apt-get update falhou")
    log_info "Instalando dependências base..."
    sudo apt-get install -y \
      zsh tmux git curl wget unzip build-essential gcc g++ make \
      fzf ripgrep tree gettext gpg golang-go \
      cmake ninja-build pkg-config libtool libtool-bin \
      autoconf automake luarocks || \
      ERRORS+=("Alguns pacotes apt falharam — verifique manualmente")
    ;;
  dnf)
    log_info "Atualizando pacotes (dnf)..."
    sudo dnf update -y || true
    sudo dnf install -y \
      zsh tmux git curl wget unzip gcc g++ make \
      fzf ripgrep tree gettext gnupg golang \
      cmake ninja-build pkg-config libtool \
      autoconf automake luarocks || \
      ERRORS+=("Alguns pacotes dnf falharam — verifique manualmente")
    ;;
  pacman)
    log_info "Atualizando pacotes (pacman)..."
    sudo pacman -Syu --noconfirm || true
    # man-db/man-pages/pandoc-cli/jq: documentacao dentro do nvim (nvim/lua/plugins/docs.lua)
    # translate-shell: <leader>tp · tree-sitter-cli: parsers do nvim · github-cli: credencial do git/.gitconfig
    sudo pacman -S --noconfirm --needed \
      zsh tmux git curl wget unzip gcc make \
      fzf ripgrep tree gettext gnupg go \
      cmake ninja pkgconf libtool \
      autoconf automake luarocks \
      fd bat lazygit ghostty \
      man-db man-pages pandoc-cli jq \
      translate-shell tree-sitter-cli github-cli htop \
      yazi 7zip zip arduino-cli picocom || \
      ERRORS+=("Alguns pacotes pacman falharam — verifique manualmente")
    ;;
  zypper)
    log_info "Atualizando pacotes (zypper)..."
    sudo zypper refresh || true
    sudo zypper install -y \
      zsh tmux git curl wget unzip gcc gcc-c++ make \
      fzf ripgrep tree gettext gnupg go \
      cmake ninja pkg-config libtool \
      autoconf automake luarocks || \
      ERRORS+=("Alguns pacotes zypper falharam — verifique manualmente")
    ;;
  esac

  # Clipboard — wl-clipboard (Wayland) ou xclip (X11)
  if ! command -v wl-copy &>/dev/null && ! command -v xclip &>/dev/null; then
    log_info "Instalando suporte a clipboard do sistema para Neovim..."
    case "$PKG_MANAGER" in
      apt)    sudo apt-get install -y wl-clipboard 2>/dev/null || sudo apt-get install -y xclip 2>/dev/null || true ;;
      dnf)    sudo dnf install -y wl-clipboard 2>/dev/null || sudo dnf install -y xclip 2>/dev/null || true ;;
      pacman) sudo pacman -S --noconfirm --needed wl-clipboard 2>/dev/null || sudo pacman -S --noconfirm --needed xclip 2>/dev/null || true ;;
      zypper) sudo zypper install -y wl-clipboard 2>/dev/null || sudo zypper install -y xclip 2>/dev/null || true ;;
    esac
    log_ok "Clipboard instalado."
  else
    log_ok "Clipboard do sistema já disponível."
  fi

  # Dependências para compilar linguagens via asdf (Ruby, Python, PHP)
  if [ "$PKG_MANAGER" = "apt" ]; then
    log_info "Instalando dependências para asdf (Node.js, Python, Ruby)..."
    sudo apt-get install -y \
      libssl-dev libreadline-dev zlib1g-dev \
      libbz2-dev libsqlite3-dev libffi-dev \
      liblzma-dev libncurses5-dev libgdbm-dev \
      libyaml-dev rustc || \
      ERRORS+=("Algumas dependências asdf falharam")
  elif [ "$PKG_MANAGER" = "pacman" ]; then
    log_info "Instalando dependências para asdf (Ruby, Python, PHP)..."
    sudo pacman -S --noconfirm --needed \
      libyaml rust re2c bison libxslt oniguruma \
      libzip libsodium postgresql-libs gd icu \
      libpng libjpeg-turbo freetype2 tidy patch openssl-3 || \
      ERRORS+=("Algumas dependências asdf (pacman) falharam")
  fi

  # bat (pode ser batcat no Ubuntu)
  if ! command -v bat &>/dev/null && ! command -v batcat &>/dev/null; then
    sudo apt-get install -y bat 2>/dev/null || sudo apt-get install -y batcat 2>/dev/null || true
  fi

  # fd
  if ! command -v fd &>/dev/null; then
    mkdir -p "$HOME/.local/bin"
    sudo apt-get install -y fd-find 2>/dev/null && \
      ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd" 2>/dev/null || true
  fi

  # Neovim: baixa binário pré-compilado do GitHub detectando arquitetura
  if ! command -v nvim &>/dev/null; then
    log_info "Instalando Neovim (binário pré-compilado)..."
    ARCH="$(uname -m)"
    if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
      NVIM_TARBALL="nvim-linux-arm64.tar.gz"
      NVIM_DIR="nvim-linux-arm64"
    else
      NVIM_TARBALL="nvim-linux-x86_64.tar.gz"
      NVIM_DIR="nvim-linux-x86_64"
    fi
    NVIM_URL="https://github.com/neovim/neovim/releases/download/stable/${NVIM_TARBALL}"
    curl -Lo /tmp/nvim.tar.gz "$NVIM_URL" && \
      sudo tar -xzf /tmp/nvim.tar.gz -C /opt && \
      sudo ln -sf /opt/${NVIM_DIR}/bin/nvim /usr/local/bin/nvim && \
      rm -f /tmp/nvim.tar.gz && \
      log_ok "Neovim instalado: $(nvim --version | head -1)" || \
      ERRORS+=("Falha ao instalar Neovim — instale manualmente")
  else
    log_ok "Neovim já instalado: $(nvim --version | head -1)"
  fi

  # Starship
  if ! command -v starship &>/dev/null; then
    log_info "Instalando Starship..."
    curl -sS https://starship.rs/install.sh | sh -s -- --yes || \
      ERRORS+=("Falha ao instalar Starship")
  else
    log_ok "Starship já instalado."
  fi

  # lazygit
  if ! command -v lazygit &>/dev/null; then
    log_info "Instalando lazygit..."
    LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" \
      | grep '"tag_name"' | sed 's/.*"v\([^"]*\)".*/\1/')
    if [ -n "$LAZYGIT_VERSION" ]; then
      ARCH="$(uname -m)"
      [ "$ARCH" = "aarch64" ] && LG_ARCH="arm64" || LG_ARCH="x86_64"
      curl -Lo /tmp/lazygit.tar.gz \
        "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_Linux_${LG_ARCH}.tar.gz" && \
        tar -xf /tmp/lazygit.tar.gz -C /tmp lazygit && \
        sudo install /tmp/lazygit /usr/local/bin && \
        rm -f /tmp/lazygit.tar.gz /tmp/lazygit && \
        log_ok "lazygit instalado." || \
        ERRORS+=("Falha ao instalar lazygit")
    fi
  else
    log_ok "lazygit já instalado."
  fi
  
  # Fontes
  log_info "Instalando fontes JetBrains Mono e Fira Code..."
  FONT_DIR="$HOME/.local/share/fonts"
  mkdir -p "$FONT_DIR"
  
  # JetBrains Mono Nerd Font (necessário para ícones no Neovim)
  if [ ! -f "$FONT_DIR/JetBrainsMonoNerdFont-Regular.ttf" ]; then
    log_info "Baixando JetBrains Mono Nerd Font..."
    curl -fLo /tmp/JetBrainsMonoNF.tar.xz \
      "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.2.1/JetBrainsMono.tar.xz" && \
      mkdir -p /tmp/JetBrainsMonoNF && \
      tar -xf /tmp/JetBrainsMonoNF.tar.xz -C /tmp/JetBrainsMonoNF && \
      cp /tmp/JetBrainsMonoNF/*.ttf "$FONT_DIR/" 2>/dev/null || true && \
      rm -rf /tmp/JetBrainsMonoNF /tmp/JetBrainsMonoNF.tar.xz && \
      log_ok "JetBrains Mono Nerd Font instalado." || \
      log_warn "Falha ao instalar JetBrains Mono Nerd Font"
  else
    log_ok "JetBrains Mono Nerd Font já instalado."
  fi

  # Fira Code Nerd Font
  if [ ! -f "$FONT_DIR/FiraCodeNerdFont-Regular.ttf" ]; then
    log_info "Baixando Fira Code Nerd Font..."
    curl -fLo /tmp/FiraCodeNF.tar.xz \
      "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.2.1/FiraCode.tar.xz" && \
      mkdir -p /tmp/FiraCodeNF && \
      tar -xf /tmp/FiraCodeNF.tar.xz -C /tmp/FiraCodeNF && \
      cp /tmp/FiraCodeNF/*.ttf "$FONT_DIR/" 2>/dev/null || true && \
      rm -rf /tmp/FiraCodeNF /tmp/FiraCodeNF.tar.xz && \
      log_ok "Fira Code Nerd Font instalado." || \
      log_warn "Falha ao instalar Fira Code Nerd Font"
  else
    log_ok "Fira Code Nerd Font já instalado."
  fi
  
  # Atualizar cache de fontes
  if command -v fc-cache &>/dev/null; then
    log_info "Atualizando cache de fontes..."
    fc-cache -f "$FONT_DIR" 2>/dev/null || true
  fi
}

# ---------------------------------------------------------------------------
# Instala dependências de acordo com o OS
# ---------------------------------------------------------------------------
if [ "$OS" = "macos" ]; then
  install_macos_deps
elif [ "$OS" = "linux" ]; then
  install_linux_deps
fi

# ---------------------------------------------------------------------------
# asdf — Version Manager para múltiplas linguagens
# ---------------------------------------------------------------------------
log_info "Configurando asdf..."
export ASDF_DIR="$HOME/.asdf"

# No macOS, asdf vem via Homebrew
if [ "$OS" = "macos" ] && [ -f /opt/homebrew/opt/asdf/libexec/asdf.sh ]; then
  export ASDF_DIR="/opt/homebrew/opt/asdf"
  . "$ASDF_DIR/libexec/asdf.sh"
  log_ok "asdf carregado via Homebrew."
elif [ "$OS" = "macos" ]; then
  # asdf >= 0.16 (Homebrew): binario unico, sem asdf.sh; basta por os shims no PATH.
  # Nao clonar o 0.14 aqui: ~/.asdf e a pasta de DADOS do asdf novo.
  mkdir -p "$HOME/.asdf/shims"
  export PATH="$HOME/.asdf/shims:$PATH"
  log_ok "asdf carregado via Homebrew (shims no PATH)."
# No Linux, clona do GitHub
elif [ ! -d "$HOME/.asdf" ]; then
  log_info "Instalando asdf..."
  git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch v0.14.0 || \
    ERRORS+=("Falha ao instalar asdf")
  export ASDF_DIR="$HOME/.asdf"
  [ -f "$ASDF_DIR/asdf.sh" ] && . "$ASDF_DIR/asdf.sh"
  log_ok "asdf instalado e carregado."
else
  export ASDF_DIR="$HOME/.asdf"
  [ -f "$ASDF_DIR/asdf.sh" ] && . "$ASDF_DIR/asdf.sh"
  # sem git pull: o clone fica fixo na tag v0.14.0
  log_ok "asdf carregado."
fi

# Verifica se asdf carregou corretamente
if ! command -v asdf &>/dev/null; then
  ERRORS+=("asdf não carregou corretamente — verifique o PATH")
fi

# ---------------------------------------------------------------------------
# Instalar plugins asdf
# ---------------------------------------------------------------------------
# `asdf global` saiu no asdf 0.16 (o do Homebrew); no 0.14 (clonado no Linux) `asdf set` ainda nao existe
asdf_set_global() {
  if asdf help 2>/dev/null | grep -q '^asdf set'; then
    asdf set -u "$1" "$2"
  else
    asdf global "$1" "$2"
  fi
}

# O Arch usa OpenSSL 4 e o Python 3.12 / PHP 8.3 so compilam com o 3 (pacote openssl-3, instalado ao lado)
with_openssl3() {
  local pc=/usr/lib/openssl-3/pkgconfig
  if [ -d "$pc" ]; then
    PKG_CONFIG_PATH="$pc:$PKG_CONFIG_PATH" CPPFLAGS="-I/usr/include/openssl-3" LDFLAGS="-L/usr/lib/openssl-3" "$@"
  else
    "$@"
  fi
}

# Ja existe uma versao global utilizavel? Entao nao instala outra nem troca a que voce escolheu.
asdf_has_global() { (cd "$HOME" && asdf where "$1") &>/dev/null; }

install_asdf_plugin() {
  local plugin_name="$1"
  if ! asdf plugin list | grep -q "^${plugin_name}$"; then
    log_info "Adicionando plugin asdf: $plugin_name"
    asdf plugin add "$plugin_name" || ERRORS+=("Falha ao adicionar plugin $plugin_name")
  else
    log_ok "Plugin asdf $plugin_name já adicionado."
  fi
}

if command -v asdf &>/dev/null; then
  install_asdf_plugin "nodejs"
  install_asdf_plugin "python"
  install_asdf_plugin "ruby"
  install_asdf_plugin "php"
  
  # ---------------------------------------------------------------------------
  # Node.js via asdf (necessário para LSP servers: copilot, typescript, etc.)
  # ---------------------------------------------------------------------------
  if ! asdf_has_global nodejs; then
    log_info "Instalando Node.js LTS via asdf..."
    # Importar chaves GPG do Node.js (necessário no Linux)
    if [ "$OS" = "linux" ]; then
      bash -c '${ASDF_DATA_DIR:=$HOME/.asdf}/plugins/nodejs/bin/import-release-team-keyring' 2>/dev/null || true
    fi
    asdf install nodejs lts && \
      asdf_set_global nodejs lts && \
      log_ok "Node.js instalado: $(node --version 2>/dev/null || echo 'será disponível no próximo shell')" || \
      ERRORS+=("Falha ao instalar Node.js via asdf")
  else
    log_ok "Node.js já instalado via asdf: $(cd "$HOME" && basename "$(asdf where nodejs)")"
  fi
  
  # ---------------------------------------------------------------------------
  # Python via asdf (necessário para pyright, ruff via Mason)
  # ---------------------------------------------------------------------------
  PYTHON_VERSION="3.12.7"
  if ! asdf_has_global python; then
    log_info "Instalando Python $PYTHON_VERSION via asdf..."
    with_openssl3 asdf install python "$PYTHON_VERSION" && \
      asdf_set_global python "$PYTHON_VERSION" && \
      log_ok "Python instalado: $(python --version 2>/dev/null)" || \
      ERRORS+=("Falha ao instalar Python via asdf")
  else
    log_ok "Python já instalado via asdf: $(cd "$HOME" && basename "$(asdf where python)")"
  fi
  
  # Instalar pip packages globais necessários
  if asdf_has_global python && command -v pip &>/dev/null; then
    log_info "Instalando ferramentas Python globais..."
    pip install --upgrade pip setuptools wheel || true
    pip install pynvim || ERRORS+=("Falha ao instalar pynvim")
    asdf reshim python || true
  fi
  
  # ---------------------------------------------------------------------------
  # Ruby via asdf (necessário para projetos Ruby/Rails)
  # ---------------------------------------------------------------------------
  RUBY_VERSION="3.3.6"
  if ! asdf_has_global ruby; then
    log_info "Instalando Ruby $RUBY_VERSION via asdf..."
    asdf install ruby "$RUBY_VERSION" && \
      asdf_set_global ruby "$RUBY_VERSION" && \
      log_ok "Ruby instalado: $(ruby --version 2>/dev/null)" || \
      ERRORS+=("Falha ao instalar Ruby via asdf")
  else
    log_ok "Ruby já instalado via asdf: $(cd "$HOME" && basename "$(asdf where ruby)")"
  fi
  
  # Instalar gem neovim (necessário para plugins nvim)
  if command -v gem &>/dev/null; then
    log_info "Instalando gem neovim..."
    gem install neovim || ERRORS+=("Falha ao instalar gem neovim")
    asdf reshim ruby || true
  fi
  
  # ---------------------------------------------------------------------------
  # PHP via asdf (necessário para projetos Laravel/WordPress)
  # ---------------------------------------------------------------------------
  PHP_VERSION="8.3.14"
  if ! asdf_has_global php; then
    log_info "Instalando PHP $PHP_VERSION via asdf..."
    
    # No macOS, configurar PKG_CONFIG_PATH para encontrar libs do Homebrew
    if [ "$OS" = "macos" ]; then
      log_info "Configurando variáveis de ambiente para compilar PHP no macOS..."
      
      # Detectar arquitetura (ARM ou Intel)
      if [ -d "/opt/homebrew" ]; then
        BREW_PREFIX="/opt/homebrew"
      else
        BREW_PREFIX="/usr/local"
      fi
      
      export PKG_CONFIG_PATH="$BREW_PREFIX/opt/icu4c/lib/pkgconfig:$BREW_PREFIX/opt/krb5/lib/pkgconfig:$BREW_PREFIX/opt/libedit/lib/pkgconfig:$BREW_PREFIX/opt/libxml2/lib/pkgconfig:$BREW_PREFIX/opt/zlib/lib/pkgconfig:$PKG_CONFIG_PATH"
      export PATH="$BREW_PREFIX/opt/bison/bin:$BREW_PREFIX/opt/re2c/bin:$PATH"
      
      log_ok "Variáveis configuradas para usar libs do Homebrew."
    fi
    
    # No Linux, instalar TODAS as dependências do PHP antes
    if [ "$OS" = "linux" ] && [ "$PKG_MANAGER" = "apt" ]; then
      log_info "Instalando dependências completas do PHP (isso pode demorar)..."
      log_info "Estas libs garantem que todas as extensões PHP sejam compiladas corretamente."

      sudo apt-get install -y \
        autoconf bison re2c pkg-config \
        libxml2-dev libcurl4-openssl-dev \
        libssl-dev libsqlite3-dev \
        libonig-dev libzip-dev \
        libpng-dev libjpeg-dev libfreetype6-dev libwebp-dev \
        libgd-dev libbz2-dev \
        libreadline-dev libedit-dev \
        libicu-dev libgmp-dev \
        libpq-dev \
        libsodium-dev \
        libargon2-dev \
        libtidy-dev \
        libxslt1-dev \
        libldap2-dev \
        libsasl2-dev \
        libkrb5-dev \
        libc-client-dev \
        2>/dev/null || \
        log_warn "Algumas dependências do PHP falharam — PHP pode não compilar todas as extensões"
      
      log_ok "Dependências do PHP instaladas."
      log_info "Extensões que serão habilitadas: mbstring, xml, curl, gd, zip, intl, bcmath, gmp, pdo_mysql, pdo_pgsql, soap, sodium, exif, pcntl, opcache"
    fi
    
    # Instalar PHP via asdf
    log_info "Compilando PHP $PHP_VERSION (pode levar 5-10 minutos)..."
    if with_openssl3 asdf install php "$PHP_VERSION"; then
      asdf_set_global php "$PHP_VERSION"
      log_ok "PHP instalado: $(php --version 2>/dev/null | head -1)"
      
      # Verificar extensões instaladas
      log_info "Verificando extensões PHP instaladas..."
      php -m | grep -E "(mbstring|xml|curl|gd|zip|intl|pdo_mysql)" >/dev/null 2>&1 && \
        log_ok "Extensões principais verificadas." || \
        log_warn "Algumas extensões podem estar faltando — verifique com: php -m"
    else
      ERRORS+=("Falha ao compilar PHP via asdf — verifique os logs em ~/.asdf/installs/php/$PHP_VERSION/")
      log_err "Se houver erros de compilação, instale as dependências manualmente e tente novamente."
    fi
  else
    log_ok "PHP já instalado via asdf: $(cd "$HOME" && basename "$(asdf where php)")"
  fi
  
  # Instalar Composer (gerenciador de pacotes PHP)
  if command -v php &>/dev/null && ! command -v composer &>/dev/null; then
    log_info "Instalando Composer..."
    mkdir -p "$HOME/.local/bin"   # o instalador falha se a pasta nao existir
    curl -sS https://getcomposer.org/installer | php -- --install-dir="$HOME/.local/bin" --filename=composer && \
      chmod +x "$HOME/.local/bin/composer" && \
      asdf reshim php || true && \
      log_ok "Composer instalado." || \
      ERRORS+=("Falha ao instalar Composer")
  fi
  
  # ---------------------------------------------------------------------------
  # Reshim asdf para disponibilizar os comandos
  # ---------------------------------------------------------------------------
  log_info "Executando asdf reshim..."
  asdf reshim || true
  
else
  ERRORS+=("asdf não está disponível — reabra o terminal")
fi

# ---------------------------------------------------------------------------
# Zsh plugins
# ---------------------------------------------------------------------------
# Garante que .local/bin existe (usado para fd e outros binários locais)
mkdir -p "$HOME/.local/bin"

ZSH_PLUGIN_DIR="$HOME/.zsh"
mkdir -p "$ZSH_PLUGIN_DIR"

log_info "Instalando plugins do Zsh..."

if [ ! -d "$ZSH_PLUGIN_DIR/zsh-autosuggestions" ]; then
  git clone https://github.com/zsh-users/zsh-autosuggestions \
    "$ZSH_PLUGIN_DIR/zsh-autosuggestions"
  log_ok "zsh-autosuggestions instalado."
else
  git_pull_if_dirty "$ZSH_PLUGIN_DIR/zsh-autosuggestions" "zsh-autosuggestions"
  log_ok "zsh-autosuggestions pronto."
fi

if [ ! -d "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting" ]; then
  git clone https://github.com/zsh-users/zsh-syntax-highlighting \
    "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting"
  log_ok "zsh-syntax-highlighting instalado."
else
  git_pull_if_dirty "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting" "zsh-syntax-highlighting"
  log_ok "zsh-syntax-highlighting pronto."
fi

# ---------------------------------------------------------------------------
# TPM — Tmux Plugin Manager
# ---------------------------------------------------------------------------
log_info "Verificando TPM (Tmux Plugin Manager)..."
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
  log_ok "TPM instalado."
else
  git_pull_if_dirty "$HOME/.tmux/plugins/tpm" "TPM"
  log_ok "TPM pronto."
fi

# ---------------------------------------------------------------------------
# Symlinks
# ---------------------------------------------------------------------------
log_info "Criando symlinks..."

safe_link() {
  local src="$1"
  local dst="$2"
  local dst_dir
  dst_dir="$(dirname "$dst")"

  if [ ! -e "$src" ]; then
    log_err "Origem não encontrada, pulando: $src"
    ERRORS+=("Symlink ignorado — origem não existe: $src")
    return 1
  fi

  mkdir -p "$dst_dir"

  # Se symlink já existe
  if [ -L "$dst" ]; then
    local current_target
    current_target="$(readlink "$dst")"
    
    # Se apontam para o mesmo lugar, fazer nada
    if [ "$current_target" = "$src" ]; then
      log_ok "Linked (já correto): $dst -> $src"
      return 0
    else
      # Se apontam para lugar diferente, atualizar
      log_warn "Symlink apontava para: $current_target — atualizando para: $src"
      rm "$dst"
    fi
  elif [ -e "$dst" ]; then
    # Arquivo/diretório comum, fazer backup
    log_warn "Backup: $dst -> ${dst}.bak"
    mv "$dst" "${dst}.bak"
  fi

  ln -sf "$src" "$dst"

  if [ -L "$dst" ]; then
    log_ok "Linked: $dst -> $src"
  else
    log_err "Falhou ao criar symlink: $dst"
    ERRORS+=("Falha no symlink: $dst -> $src")
  fi
}

# Zsh
safe_link "$DOTFILES_DIR/zsh/.zshrc"             "$HOME/.zshrc"

# Starship
safe_link "$DOTFILES_DIR/starship/starship.toml" "$HOME/.config/starship.toml"

# Tmux
safe_link "$DOTFILES_DIR/tmux/.tmux.conf"        "$HOME/.tmux.conf"
mkdir -p "$HOME/.tmux/scripts"
for script in "$DOTFILES_DIR/tmux/scripts/"*.sh; do
  [ -f "$script" ] || continue
  safe_link "$script" "$HOME/.tmux/scripts/$(basename "$script")"
  chmod +x "$script"
done

# Neovim
safe_link "$DOTFILES_DIR/nvim"                   "$HOME/.config/nvim"
safe_link "$DOTFILES_DIR/yazi"                   "$HOME/.config/yazi"     # yazi: config + scripts
# clangd: C23 por padrao nos .c (no macOS ele nao le ~/.config, so ~/Library/Preferences)
if [ "$OS" = "macos" ]; then CLANGD_CONFIG="$HOME/Library/Preferences/clangd"; else CLANGD_CONFIG="$HOME/.config/clangd"; fi
safe_link "$DOTFILES_DIR/clangd"                 "$CLANGD_CONFIG"

# Git
safe_link "$DOTFILES_DIR/git/.gitconfig"         "$HOME/.gitconfig"

# Ghostty
safe_link "$DOTFILES_DIR/ghostty/config"         "$HOME/.config/ghostty/config"
safe_link "$DOTFILES_DIR/ghostty/shaders"        "$HOME/.config/ghostty/shaders"   # cursor_warp.glsl (cursor animado)
[ "$OS" = "macos" ] && safe_link "$DOTFILES_DIR/ghostty/macos.conf" "$HOME/.config/ghostty/os.conf"   # ajustes so do Mac

# ---------------------------------------------------------------------------
# Desktop do Mac (OmniWM, barra, atalhos, inicio no login) — ver macos/README.md
# ---------------------------------------------------------------------------
if [ "$OS" = "macos" ]; then
  log_info "Configurando o desktop do Mac..."
  bash "$DOTFILES_DIR/macos/install.sh" || ERRORS+=("Desktop do Mac incompleto — rode: $DOTFILES_DIR/macos/install.sh")
fi

# ---------------------------------------------------------------------------
# TPM Plugins — instala headless após symlinks (precisa do .tmux.conf)
# ---------------------------------------------------------------------------
log_info "Instalando plugins do TPM (tmux-resurrect, tmux-continuum)..."
TPM_INSTALL="$HOME/.tmux/plugins/tpm/bin/install_plugins"
if [ -f "$TPM_INSTALL" ] && [ -f "$HOME/.tmux.conf" ]; then
  TMUX_PLUGIN_MANAGER_PATH="$HOME/.tmux/plugins" \
    "$TPM_INSTALL" && \
    log_ok "Plugins do TPM instalados (sessões serão salvas/restauradas automaticamente)." || \
    log_warn "Falha ao instalar plugins do TPM — abra o tmux e pressione <prefix>+I manualmente"
else
  log_warn "TPM ou .tmux.conf não encontrado — pulando instalação de plugins"
  ERRORS+=("Plugins do TPM não instalados — rode: ~/.tmux/plugins/tpm/bin/install_plugins")
fi

# ---------------------------------------------------------------------------
# Verificação dos symlinks criados
# ---------------------------------------------------------------------------
echo ""
log_info "Verificando symlinks criados:"
LINKS=(
  "$HOME/.zshrc"
  "$HOME/.config/starship.toml"
  "$HOME/.tmux.conf"
  "$HOME/.config/nvim"
  "$HOME/.gitconfig"
  "$HOME/.config/ghostty/config"
  "$HOME/.config/ghostty/shaders"
  "$HOME/.config/yazi"
  "$CLANGD_CONFIG"
)
for link in "${LINKS[@]}"; do
  if [ -L "$link" ]; then
    printf "  \033[1;32m✔\033[0m  %s -> %s\n" "$link" "$(readlink "$link")"
  else
    printf "  \033[1;31m✘\033[0m  %s  (NÃO criado)\n" "$link"
    ERRORS+=("Symlink não criado: $link")
  fi
done

# ---------------------------------------------------------------------------
# Mudar shell padrão para zsh (se necessário)
# ---------------------------------------------------------------------------
if command -v zsh &>/dev/null; then
  ZSH_PATH="$(command -v zsh)"
  if [ "$SHELL" != "$ZSH_PATH" ]; then
    log_info "Alterando shell padrão para zsh..."
    if ! grep -qF "$ZSH_PATH" /etc/shells; then
      echo "$ZSH_PATH" | sudo tee -a /etc/shells
    fi
    chsh -s "$ZSH_PATH" || ERRORS+=("Falha ao alterar shell para zsh — rode: chsh -s $(command -v zsh)")
    log_ok "Shell padrão alterado para zsh."
  fi
else
  ERRORS+=("zsh não encontrado — instale manualmente e rode: chsh -s \$(which zsh)")
fi

# ---------------------------------------------------------------------------
# Neovim — instalar plugins e buildar markdown-preview
# ---------------------------------------------------------------------------
if command -v nvim &>/dev/null; then
  log_info "Instalando plugins do Neovim via Lazy.nvim (headless)..."
  # restore = versoes do lazy-lock.json do repo ("sync" atualizaria tudo e deixaria as duas maquinas diferentes)
  nvim --headless "+Lazy! restore" +qa 2>/dev/null
  # os parsers precisam acompanhar a versao do nvim-treesitter (senao: erro de query ao abrir o ":")
  nvim --headless "+lua pcall(function() require('nvim-treesitter').update():wait(600000) end)" +qa 2>/dev/null
  log_ok "Plugins do Neovim instalados."

  MKDP_PATH="$HOME/.local/share/nvim/lazy/markdown-preview.nvim/app"
  if [ -d "$MKDP_PATH" ] && command -v node &>/dev/null; then
    log_info "Buildando markdown-preview.nvim..."
    (cd "$MKDP_PATH" && npm install && git checkout yarn.lock) && \
      log_ok "markdown-preview.nvim buildado." || \
      ERRORS+=("Falha ao buildar markdown-preview.nvim — rode: cd $MKDP_PATH && npm install && git checkout yarn.lock")
  fi
else
  log_warn "nvim não encontrado — plugins serão instalados na primeira abertura."
fi

# ---------------------------------------------------------------------------
# Finalização — Rastrear estado e exibir resumo
# ---------------------------------------------------------------------------
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_ok "Setup concluído!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Atualizar arquivo de estado
update_state_file

# Exibir resumo da execução
echo ""
if [ "$IS_FIRST_RUN" = true ]; then
  log_info "✨ Este foi um setup completo de primeira vez"
else
  log_info "🔄 Setup re-executado — configurações atualizadas"
fi
echo "   Estado salvo em: $SETUP_STATE_FILE"
echo "   Última atualização: $(cat "$SETUP_STATE_FILE")"

if [ ${#ERRORS[@]} -gt 0 ]; then
  echo ""
  log_warn "Itens que precisam de atenção manual:"
  for err in "${ERRORS[@]}"; do
    echo "  - $err"
  done
fi

echo ""
echo "Próximos passos (abra um novo terminal):"
echo ""
echo "  1. Recarregue o shell para ativar asdf, zsh e todas as ferramentas:"
echo "     exec zsh -l"
echo ""
echo "  2. Verifique as versões instaladas:"
echo "     asdf current"
echo "     node --version"
echo "     python --version"
echo "     ruby --version"
echo ""
echo "  3. Abra o Neovim:  nvim"
echo "     O Lazy.nvim instalará todos os plugins automaticamente."
echo "     O Mason instalará os LSP servers (precisa de Node.js e Python)."
echo ""
echo "  4. Configs específicas desta máquina (Herd, conda, etc.):"
echo "     Crie ~/.zshrc.local — é carregado pelo .zshrc mas não está no repo."
echo ""
