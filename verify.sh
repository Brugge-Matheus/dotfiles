#!/usr/bin/env bash

# Script de verificação pós-instalação
# Execute após rodar setup.sh e recarregar o shell

echo "🔍 Verificando instalação dos dotfiles..."
echo ""

ERRORS=0

# Fora de um zsh interativo o asdf pode nao estar no PATH; e as versoes que valem sao as globais, nao as desta pasta
[ -d "$HOME/.asdf/shims" ] && PATH="$HOME/.asdf/shims:$PATH"
cd "$HOME" || exit 1

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

check() {
  local name="$1"
  local cmd="$2"
  
  if eval "$cmd" &>/dev/null; then
    echo -e "${GREEN}✅${NC} $name"
  else
    echo -e "${RED}❌${NC} $name"
    ((ERRORS++))
  fi
}

check_version() {
  local name="$1"
  local cmd="$2"
  
  if command -v "$cmd" &>/dev/null; then
    # o tmux so entende -V
    if [ "$cmd" = tmux ]; then version=$(tmux -V); else version=$("$cmd" --version 2>&1 | head -1); fi
    echo -e "${GREEN}✅${NC} $name: $version"
  else
    echo -e "${RED}❌${NC} $name: não encontrado"
    ((ERRORS++))
  fi
}

# Opcional: so uma funcionalidade depende disso, entao avisa sem contar como erro
check_optional() {
  if command -v "$1" &>/dev/null; then
    echo -e "${GREEN}✅${NC} $1"
  else
    echo -e "${YELLOW}⚠️${NC}  $1 ausente — $2"
  fi
}

check_symlink() {
  local name="$1"
  local path="$2"
  
  if [ -L "$path" ] && [ ! -e "$path" ]; then
    echo -e "${RED}❌${NC} $name: $path -> $(readlink "$path") (link quebrado)"
    ((ERRORS++))
  elif [ -L "$path" ]; then
    target=$(readlink "$path")
    echo -e "${GREEN}✅${NC} $name: $path -> $target"
  else
    echo -e "${RED}❌${NC} $name: $path (não é symlink)"
    ((ERRORS++))
  fi
}

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📦 Ferramentas do Sistema"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
check_version "Zsh" "zsh"
check_version "Tmux" "tmux"
check_version "Neovim" "nvim"
check_version "Git" "git"
check_version "Starship" "starship"
check_version "fzf" "fzf"
check_version "ripgrep" "rg"
check "fd" "command -v fd"
check "bat" "command -v bat || command -v batcat"
check "lazygit" "command -v lazygit"
check_optional ghostty "terminal (no macOS o app nao poe o comando no PATH fora dele)"
check_optional yazi "gerenciador de arquivos (comando y)"
check_optional tree-sitter "compila os parsers do nvim"
check_optional pandoc "documentacao no nvim (<leader>cK)"
check_optional jq "documentacao no nvim (<leader>cK)"
check_optional trans "traducao no nvim (<leader>tp)"
check_optional claude "traducao de documentacao no nvim (<leader>cT)"
check_optional arduino-cli "Arduino/ESP32 no nvim (<leader>m)"
check_optional gh "credencial do GitHub por HTTPS (git/.gitconfig)"
check_optional htop "popup do tmux (Ctrl+b Ctrl+h)"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔧 asdf"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
check_version "asdf" "asdf"

if command -v asdf &>/dev/null; then
  echo ""
  echo "Versões instaladas:"
  (cd "$HOME" && asdf current 2>/dev/null) || echo "  Nenhuma versão instalada ainda"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌐 Linguagens (via asdf)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
check_version "Node.js" "node"
check_version "npm" "npm"
check_version "Python" "python"
check_version "pip" "pip"
check_version "Ruby" "ruby"
check_version "gem" "gem"
check_version "PHP" "php"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔗 Symlinks"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
check_symlink "Zsh config" "$HOME/.zshrc"
check_symlink "Starship config" "$HOME/.config/starship.toml"
check_symlink "Tmux config" "$HOME/.tmux.conf"
check_symlink "Neovim config" "$HOME/.config/nvim"
check_symlink "Git config" "$HOME/.gitconfig"
check_symlink "Ghostty config" "$HOME/.config/ghostty/config"
check_symlink "Ghostty shaders" "$HOME/.config/ghostty/shaders"
check_symlink "Yazi config" "$HOME/.config/yazi"
if [ "$(uname -s)" = "Darwin" ]; then
  check_symlink "clangd config" "$HOME/Library/Preferences/clangd"
  check_symlink "Ghostty (ajustes do Mac)" "$HOME/.config/ghostty/os.conf"
  check_symlink "OmniWM (janelas)" "$HOME/.config/omniwm/settings.luau"
  check_symlink "OmniWM (atalhos)" "$HOME/.config/omniwm/init.luau"
  check_symlink "OmniWM (barra)" "$HOME/.config/omniwm/shell/terminal"
  check_symlink "OmniWM (launcher)" "$HOME/.config/omniwm/launcher"
else
  check_symlink "clangd config" "$HOME/.config/clangd"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🧩 Plugins"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
check "zsh-autosuggestions" "[ -d $HOME/.zsh/zsh-autosuggestions ]"
check "zsh-syntax-highlighting" "[ -d $HOME/.zsh/zsh-syntax-highlighting ]"
check "TPM (Tmux Plugin Manager)" "[ -d $HOME/.tmux/plugins/tpm ]"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🐍 Pacotes Python"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if command -v pip &>/dev/null; then
  if pip show pynvim &>/dev/null; then
    echo -e "${GREEN}✅${NC} pynvim instalado"
  else
    echo -e "${RED}❌${NC} pynvim NÃO instalado (execute: pip install pynvim)"
    ((ERRORS++))
  fi
else
  echo -e "${YELLOW}⚠️${NC}  pip não encontrado"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💎 Gems Ruby"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if command -v gem &>/dev/null; then
  if gem list | grep -q "^neovim "; then
    echo -e "${GREEN}✅${NC} gem neovim instalado"
  else
    echo -e "${RED}❌${NC} gem neovim NÃO instalado (execute: gem install neovim)"
    ((ERRORS++))
  fi
else
  echo -e "${YELLOW}⚠️${NC}  gem não encontrado"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔍 Shell"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ "$SHELL" = "$(command -v zsh)" ]; then
  echo -e "${GREEN}✅${NC} Shell padrão: $SHELL"
else
  echo -e "${YELLOW}⚠️${NC}  Shell padrão: $SHELL (deveria ser zsh)"
  echo "    Execute: chsh -s \$(which zsh)"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $ERRORS -eq 0 ]; then
  echo -e "${GREEN}✨ Instalação completa! Tudo funcionando.${NC}"
  echo ""
  echo "Próximos passos:"
  echo "  1. Abra o Neovim: nvim"
  echo "     (Lazy.nvim instalará plugins automaticamente)"
  echo ""
  echo "  2. Abra o Tmux e pressione: Ctrl+b + I"
  echo "     (Para instalar plugins do TPM)"
  echo ""
  echo "  3. Crie ~/.zshrc.local para configs específicas desta máquina"
else
  echo -e "${RED}❌ Encontrados $ERRORS problemas.${NC}"
  echo ""
  echo "Sugestões:"
  echo "  - Execute: exec zsh -l"
  echo "  - Verifique erros no setup.sh"
  echo "  - Rode: asdf reshim"
  echo "  - Veja: ~/.zshrc para verificar se asdf está carregado"
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
