# 📂 Yazi — gerenciador de arquivos no terminal

Abre com **`SUPER + Y`** (num Ghostty) ou com **`y`** no shell (ao sair com `q` o shell entra na pasta onde você parou; `Q` sai sem mudar).
O Thunar (gráfico) continua em `SUPER + E`. Config em `yazi/` (`yazi.toml`, `keymap.toml`, `theme.toml`, `scripts/`), tema "Terminal Refinado".

| Tecla | Ação |
|---|---|
| `h` `j` `k` `l` / setas | sair da pasta · descer · subir · entrar/abrir |
| `Enter` / `o` | abrir no app padrão (texto abre no nvim) |
| `O` | abrir com… (lista os apps para aquele tipo: nvim, VS Code, Zen, qimgv, GIMP, mpv, VLC…) |
| `W` | abrir com **qualquer** app instalado (rofi, como o "abrir com" do Thunar) |
| `Espaço` | marcar/desmarcar · `v` modo seleção · `Ctrl+a` marca tudo |
| `y` / `x` / `p` | copiar · recortar · colar (`P` cola sobrescrevendo) |
| `d` / `D` | mandar para a lixeira · apagar de vez |
| `a` / `r` | criar (termina com `/` = pasta) · renomear (`A` cria vários) |
| `.` | mostrar/ocultar arquivos ocultos |
| `C` | **compactar** os selecionados (escolhe zip, tar.gz, tar.zst, tar.xz ou 7z e o nome) |
| `E` | **descompactar** numa pasta com o nome do arquivo (zip, rar, 7z, tar.*, iso…) |
| `s` / `S` | buscar por nome (fd) · por conteúdo (ripgrep) |
| `z` | pular para arquivo/pasta com fzf |
| `cc` `cf` `cd` | copiar caminho · nome · pasta para a área de transferência |
| `gd` `gh` `g Espaço` | ir para Downloads · home · escolher pasta |
| `t` `[` `]` | nova aba · aba anterior · próxima (`1`..`9` pula) |
| `m` + `s/m/p/n` | coluna: tamanho · data · permissões · nenhuma |
| `~` ou `F1` | ajuda com todas as teclas |
| `q` | sair |

Dependências (já em `arch/packages`): `yazi`, `7zip`, `unzip`/`zip`, `libarchive` (bsdtar), `fd`, `ripgrep`, `fzf`, `ffmpegthumbnailer`, `poppler`, `jq`.
Opcionais: `zoxide` (tecla `Z`: pular para pastas usadas), `ouch`.
