# Dotfiles

Configuração completa do ambiente de desenvolvimento com Zsh, Neovim, Tmux, Starship e mais.
Usada em duas máquinas: **MacBook M4 Pro (macOS)** e **Avell (Arch Linux + Hyprland)**.

## 🚀 Instalação Rápida

```bash
git clone https://github.com/Brugge-Matheus/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash setup.sh
```

Após a instalação:
```bash
exec zsh -l
bash ~/dotfiles/verify.sh   # confere ferramentas, links e versões
```

O `setup.sh` serve para os dois sistemas e pode ser rodado de novo sem medo. No Arch, o ambiente
gráfico é separado: siga o [`arch/README.md`](arch/README.md). No macOS, ele já chama o
[`macos/install.sh`](macos/README.md), que monta o desktop.

| | macOS | Arch |
|---|---|---|
| Pacotes | Homebrew | pacman (AUR só no `arch/install.sh`) |
| asdf | Homebrew (>= 0.16, só shims no PATH) | clone v0.14.0 em `~/.asdf` |
| Config do clangd | `~/Library/Preferences/clangd` | `~/.config/clangd` |
| Repetição de tecla | `defaults` no `setup.sh` (60/s após 250 ms) | `hypr/hyprland.lua` (50/s após 250 ms) |
| Ghostty: ajustes próprios | `ghostty/macos.conf` | — |
| Yazi: `C` e `W` | `fzf` no terminal | janela do rofi |
| Arduino | instala os cores e o Rosetta (AVR) | cores: ver [Arduino](#arduino--esp32) |
| Desktop | OmniWM: [`macos/install.sh`](macos/README.md) | Hyprland: `arch/install.sh` e `arch/install/*.sh` |

## 📦 O que está incluído

- **Zsh**: Shell com plugins (autosuggestions, syntax-highlighting)
- **Neovim**: Editor com Lazy.nvim e LSP servers via Mason
- **Tmux**: Terminal multiplexer com TPM
- **Starship**: Prompt personalizado
- **Ghostty**: Terminal, com cursor animado (shader)
- **Yazi**: Gerenciador de arquivos no terminal (`y`) — teclas em [`arch/YAZI.md`](arch/YAZI.md)
- **asdf**: Gerenciador de versões para Node.js, Python, Ruby, PHP
- **Git**: Configurações globais

> 🐧 **Desktop Arch Linux + Hyprland:** a configuração do ambiente gráfico (Hyprland,
> drivers NVIDIA Optimus, áudio, tema dark) vive em **[`arch/`](arch/README.md)** —
> com os atalhos documentados em **[`arch/KEYBINDS.md`](arch/KEYBINDS.md)**.
>
> 🍎 **Desktop no Mac:** as mesmas teclas e a mesma barra, com o OmniWM — em **[`macos/`](macos/README.md)**,
> com a tabela de atalhos Arch ↔ Mac em **[`macos/KEYBINDS.md`](macos/KEYBINDS.md)**.

## 🛠️ Ferramentas instaladas via asdf

O script usa [asdf](https://asdf-vm.com/) para gerenciar as seguintes ferramentas:

- **Node.js** (LTS): Para LSP servers (typescript-language-server, copilot, etc.)
- **Python** (3.12.7): Para LSP servers (pyright, ruff) e plugins nvim
- **Ruby** (3.3.6): Para projetos Rails
- **PHP** (8.3.14): Para projetos Laravel/WordPress (compilado, 5 a 10 minutos)

Essas versões só são instaladas se você ainda não tiver uma versão global da linguagem; o script
não troca a que você já escolheu. Pacotes globais (`npm -g`, `gem`, `pip`) são **por versão**: ao trocar
de versão, reinstale-os (ex.: `npm install -g yarn && asdf reshim nodejs`).

### Gerenciar versões

```bash
# Listar versões instaladas
asdf current

# Instalar versão específica
asdf install nodejs 20.11.0
asdf install python 3.11.8
asdf install ruby 3.2.3

# Definir versão global
asdf set -u nodejs 20.11.0   # asdf < 0.16: asdf global nodejs 20.11.0

# Definir versão local (no diretório do projeto)
asdf set python 3.11.8          # asdf < 0.16: asdf local python 3.11.8
```

## 📁 Estrutura

```
dotfiles/
├── setup.sh           # Instalação (macOS e Linux)
├── verify.sh          # Verificação pós-instalação
├── .tool-versions     # Versões do asdf
├── zsh/
│   └── .zshrc        # Configuração do Zsh
├── nvim/             # Neovim config (Lazy.nvim)
├── tmux/             # Tmux config
├── starship/         # Starship prompt
├── ghostty/          # Terminal + shader do cursor
├── yazi/             # Gerenciador de arquivos no terminal
├── clangd/           # C23 por padrão nos .c
├── git/              # Git config
├── docs/             # Manuais: gcc, arduino-cli, módulo Arduino do nvim
├── macos/            # Desktop do Mac (instalação e docs)
├── omniwm/           # Janelas, atalhos e barra do Mac (linkados pelo macos/install.sh)
├── arch/             # Desktop Arch + Hyprland (instalação e docs)
└── hypr/ waybar/ rofi/ swaync/ gtk-*/ qt6ct/ mpv/ ...   # só Arch (linkados pelo arch/install.sh)
```

## 🔧 Neovim

O Neovim usa [Lazy.nvim](https://github.com/folke/lazy.nvim) para gerenciar plugins.

Ao abrir o Neovim pela primeira vez:
```bash
nvim
```

Os plugins serão instalados automaticamente. O Mason instalará os LSP servers necessários (requer Node.js e Python via asdf).

### Atalhos extras

- **Traduzir** (`<leader>tp` pt-BR · `<leader>te` en): em visual traduz e **substitui** a seleção; em normal, a linha. `<leader>tP` / `<leader>tE` só **mostram** a tradução (e copiam), sem mexer no código. Também `:Translate pt|en` (`!` = só mostrar). Usa o `trans` (translate-shell), precisa de internet. Código: `nvim/lua/config/translate.lua`.
- **C23:** o clangd usa `-std=gnu23` nos `.c` por padrão (`clangd/config.yaml`, linkado em `~/.config/clangd` no Linux e `~/Library/Preferences/clangd` no macOS).

- **Documentação** (`<leader>cK`): abre a doc offline (DevDocs) da palavra sob o cursor: C, Go, PHP/Laravel, Ruby/Rails. Baixa sozinha na primeira abertura. `<leader>cM` busca nas **man pages**. `<leader>cT` traduz a página aberta para pt-BR com o Claude Code (`claude`), com cache.
- **Codificação** (`<leader>ce`): troca a codificação só do arquivo aberto.
- **C:** o clangd sugere funções do sistema (`fork`, `waitpid`, `open`...) e insere o `#include` certo ao aceitar, nos dois sistemas. Também sugere palavras-chave (`_Atomic`, `typeof`, `_Thread_local`...).

### Arduino / ESP32

Atalhos em `<leader>m`: `mc` compilar · `mu` compilar e gravar · `mm` monitor serial · `mb` placa · `mp` porta · `ml` bibliotecas · `mi` estado. Usa o `arduino-cli`.

O `setup.sh` instala os cores no macOS. No Arch, se ainda não existirem:
```bash
arduino-cli core update-index && arduino-cli core install esp32:esp32 arduino:avr
sudo usermod -aG uucp $USER   # acesso à porta serial (relogue depois)
```
A porta muda entre as máquinas (`/dev/ttyUSB0` no Arch, `/dev/cu.*` no Mac): escolha com `<leader>mp`.
Detalhes: [`docs/arduino-nvim-resumo.md`](docs/arduino-nvim-resumo.md) e `docs/arduino-cli-manual.pdf`.

### Plugins iguais nas duas máquinas

O `nvim/lazy-lock.json` guarda as versões. Atualize (`:Lazy update`) em **uma** máquina e faça commit do arquivo. Na outra, depois do `git pull`:
```vim
:Lazy restore
:TSUpdate
```

### LSP Servers suportados

- TypeScript/JavaScript: `typescript-language-server`
- Python: `pyright`, `ruff`
- Ruby: `ruby-lsp` (gem, fora do Mason: `gem install ruby-lsp && asdf reshim ruby`)
- PHP: `intelephense`
- Go: `gopls`
- C/C++/Arduino: `clangd`
- E mais via Mason

## 🖥️ Tmux

Terminal multiplexer com suporte a persistência de sessões via `tmux-resurrect` e `tmux-continuum`.

### Instalação dos plugins

Após abrir o Tmux pela primeira vez, instale os plugins:
```bash
tmux
# Pressione: Ctrl+b + I (maiúsculo)
```

### Persistência de Sessões

As configurações incluem salvamento automático de sessões a cada 15 minutos com `tmux-continuum`. Isso significa:

- ✅ Suas sessões serão salvas automaticamente
- ✅ Ao reiniciar a máquina, as sessões são restauradas
- ✅ Histórico de panes é mantido

**Como funciona internamente:**
1. `tmux-resurrect` salva estado de sessões, windows e panes
2. `tmux-continuum` automatiza esse salvamento a cada 15 minutos
3. Dados são armazenados em: `~/.local/share/tmux/resurrect/` (ou `~/.tmux/resurrect/`, se essa pasta já existir)
4. Ao iniciar tmux novamente, as sessões são restauradas automaticamente

### Keybinds principais

```
Prefix: Ctrl+b (padrão)

# Gerenciamento de sessões
Ctrl+b c      # Nova window
Ctrl+b n      # Próxima window
Ctrl+b p      # Window anterior
Ctrl+b ,      # Renomear window

# Navegação entre painéis (vim-style)
Ctrl+b h      # Paine à esquerda
Ctrl+b j      # Paine abaixo
Ctrl+b k      # Paine acima
Ctrl+b l      # Paine à direita

# Ressurreição de sessões (manual)
Ctrl+b Ctrl+s # Salvar manualmente
Ctrl+b Ctrl+r # Restaurar manualmente

# Plugins customizados
Ctrl+b Ctrl+l # Listar windows com fzf
Ctrl+b Ctrl+n # Abrir notas (nvim popup)
Ctrl+b Ctrl+h # Abrir htop (popup)
Ctrl+b r      # Recarregar configuração
```

### Troubleshooting do Tmux

**Sessões não são salvas:**
```bash
# Verificar se o diretório existe
ls -la ~/.local/share/tmux/resurrect/

# Se não existir, criar:
mkdir -p ~/.local/share/tmux/resurrect/

# Recarregar config
tmux source-file ~/.tmux.conf
```

**Plugins não carregam:**
```bash
# Reinstalar TPM
rm -rf ~/.tmux/plugins/tpm
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

# Reabrir tmux e instalar plugins (Ctrl+b + I)
tmux
```

## ⚙️ Configurações locais

Para adicionar configurações específicas desta máquina (que não devem ir para o repositório):

```bash
# Crie o arquivo
touch ~/.zshrc.local

# Adicione suas configs, exemplo:
# export PATH="/opt/custom/bin:$PATH"
# alias deploy="./deploy.sh"
```

Este arquivo é carregado automaticamente pelo `.zshrc` mas não está versionado.

## 🐛 Troubleshooting

### Node.js não encontrado no Neovim

```bash
# Recarregar o shell
exec zsh -l

# Verificar se asdf carregou
asdf current

# Reinstalar Node.js
asdf install nodejs lts
asdf reshim nodejs
```

### Mason falha ao instalar LSP servers

```bash
# Verificar se as dependências estão instaladas
node --version
python --version

# Reinstalar via Mason no Neovim
:Mason
# Selecione o server e pressione 'i' para instalar
```

### Erro de "query" do treesitter (ex.: ao digitar `:`)

Os parsers ficaram mais antigos que o `nvim-treesitter`. Rode `:TSUpdate` e reabra o nvim.

### `No version is set for command yarn` (ou outro comando)

O pacote foi instalado em outra versão da linguagem. Reinstale na atual: `npm install -g yarn && asdf reshim nodejs`.

### `Found a swap file`

Sobra de um nvim que fechou mal, ou o arquivo está aberto em outra janela. Se nenhum outro nvim estiver com ele, escolha `(R)ecover`, confira, e apague o swap em `~/.local/state/nvim/swap/`.

### Permissões no Ubuntu/Linux

Se encontrar erros de permissão:
```bash
# Executar sem sudo
bash setup.sh

# Para mudar o shell
chsh -s $(which zsh)
```

## 📝 Sistemas suportados

- ✅ macOS (Apple Silicon)
- ✅ Arch Linux
- ⚠️ macOS Intel, Ubuntu/Debian, Fedora, openSUSE: há suporte no script, mas não é testado (faltam yazi, pandoc e outros opcionais no Linux que não é Arch)

## 🔄 Atualizar

```bash
cd ~/dotfiles
git pull --ff-only
exec zsh -l
```

Como tudo é link simbólico, o `git pull` já aplica as configs. Rode `bash setup.sh` de novo só se entraram
pacotes ou links novos. Faça commit e push antes de trocar de máquina e não reescreva commits já enviados:
é isso que gera conflito entre as duas.

## 📚 Documentação adicional

- [asdf](https://asdf-vm.com/)
- [Neovim](https://neovim.io/)
- [Lazy.nvim](https://github.com/folke/lazy.nvim)
- [Starship](https://starship.rs/)
- [Tmux](https://github.com/tmux/tmux)

---

**Dica**: Após a instalação, reinicie o terminal e abra o Neovim para finalizar a configuração.
