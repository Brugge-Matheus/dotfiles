# 🍎 Desktop do Mac

O mesmo desktop do Arch (Hyprland + Waybar) no MacBook M4 Pro, com o [OmniWM](https://github.com/OmniNull/OmniWM):
janelas lado a lado, 10 workspaces, PiP, scratchpad e a barra "Terminal Refinado". Testado com OmniWM 0.9.8 (exige macOS 27) no macOS 27.2.

- **Atalhos (tabela Arch ↔ Mac):** [`KEYBINDS.md`](KEYBINDS.md)
- **Cores e fonte:** as mesmas de [`arch/THEME.md`](../arch/THEME.md)

Não usa sudo, não desliga o SIP e vale **só para o seu usuário**: o app fica em `~/Applications`, a configuração em
`~/.config/omniwm` e o início automático em `~/Library/LaunchAgents`. As outras contas do Mac não mudam.

## Instalação

```bash
./setup.sh                          # completo; no macOS chama o script abaixo
./macos/install.sh                  # só o desktop do Mac
./macos/install.sh --only-config    # só links, fontes e início no login
```

O `install.sh` é idempotente: completa o que faltar, atualiza o que estiver antigo e mantém o resto. No fim, diz quantas
mudanças fez (zero, se já estava tudo certo).

| Etapa | O que faz |
|---|---|
| Apps | Instala o que faltar: OmniWM, Ghostty, btop, qalc (traz Qt e gnuplot, ~350 MB) e a fonte JetBrainsMono Nerd Font |
| Atualização | OmniWM e btop, se houver versão nova no Homebrew. O Ghostty se atualiza sozinho |
| Links | `settings.luau`, `init.luau`, `shell/shell.luau`, `shell/terminal` e `launcher` → `~/.config/omniwm`. Arquivo que já existia vira `.bak` com data |
| Fontes | Copia 3 pesos para `~/.config/omniwm/shell/fonts` (a barra só enxerga fontes dessa pasta) |
| Login | Copia `com.dotfiles.omniwm.plist` para `~/Library/LaunchAgents` |
| Conferências | Avisa, sem mudar nada, sobre mesas extras, Stage Manager ligado e "Spaces separados" desligado |

## Primeira vez

O macOS não deixa um script conceder permissões; esta parte é manual.

1. Abra o OmniWM e permita **Acessibilidade** e **Monitoramento de Entrada**. O macOS pode fechar o app; é só abrir de novo.
2. Na tela de boas-vindas, escolha **Skip Setup**. O "Apply Setup" grava um modelo pronto por cima do `settings.luau`.
3. Deixe **uma única mesa** no Mission Control (F3 → X nas outras). As workspaces do OmniWM substituem as mesas.
4. No primeiro `SUPER + Q`, permita que o OmniWM controle o Ghostty.

| Permissão | Obrigatória? | Para quê |
|---|---|---|
| Acessibilidade | Sim | Mover, redimensionar e focar janelas |
| Monitoramento de Entrada | Sim | Perceber o Option esquerdo |
| Gravação de Tela | Não | Animação da troca de workspace, miniaturas e prints. Não grava vídeo nem áudio |
| Automação (Ghostty) | Para `SUPER + Q` / `Y` e o btop; outra para o app **Ghostty Nova Janela**, na primeira vez que ele abrir | Abrir janela nova no Ghostty que já está aberto |
| Gravação de Áudio do Sistema | Não | Volume de cada programa no `SUPER + M` (sem ela, só o volume geral). Peça pelo próprio painel |
| Bluetooth, Localização, Calendário | Não | Lista de dispositivos, nome do Wi-Fi e eventos nos painéis da barra |
| Arquivos e Pastas (OmniWM) | Não | Navegar em Documentos, Mesa e Downloads pelo launcher |
| Acesso Total ao Disco | **Não conceda** | Só serviria para os ícones do tray (`hiddenBar`, desligado) |

## Onde mexer

| Quero mudar | Arquivo | No Arch seria |
|---|---|---|
| Espaçamento, borda, escurecimento, gestos, workspaces | [`omniwm/settings.luau`](../omniwm/settings.luau) | `hypr/hyprland.lua` |
| Atalhos, tecla SUPER, PiP, regras de janela | [`omniwm/init.luau`](../omniwm/init.luau) | `hypr/hyprland.lua`, `hypr/scripts/pip.sh` |
| Itens do menu `SUPER + .` | [`macos/launcher/menu.sh`](launcher/menu.sh) | — |
| Ações da aba Comandos | [`macos/launcher/actions.sh`](launcher/actions.sh) | `rofi/scripts/rofi-cmds.sh` |
| Abas, teclas e cores do launcher | [`macos/launcher/launcher`](launcher/launcher) | `rofi/config.rasi` |
| Tamanho da janela do launcher | `quakeTerminal` no `omniwm/settings.luau` | `rofi/config.rasi` |
| Ordem dos módulos da barra e quem some primeiro | [`omniwm/shell/terminal/shell.luau`](../omniwm/shell/terminal/shell.luau) | `waybar/config.jsonc` |
| Um módulo da barra | `omniwm/shell/terminal/widgets/tr-*/init.luau` | `waybar/scripts/` |
| Cores | `omniwm/shell/terminal/themes/terminal.luau` | `waybar/style.css` |
| Fonte, tamanho e ícones largos | `omniwm/shell/terminal/lib/bar.luau` | `waybar/style.css` |
| Painéis que abrem no clique | `omniwm/shell/terminal/lib/look.luau` | — |
| Cidade do clima | [`omniwm/shell/shell.luau`](../omniwm/shell/shell.luau) | automático pelo IP |

Salvar já recarrega. Com erro, o OmniWM avisa e mantém a última versão boa. A janela de Settings do app grava no mesmo
`settings.luau`: confira o `git diff` depois de usá-la.

**Abrir um app fora do layout** (no fim do `init.luau`; o ID sai de `osascript -e 'id of app "Nome"'`):

```lua
wm.rule({ bundleId = "com.exemplo.app", layout = "float" })
```

## Decisões

- **OmniWM, e não yabai/AeroSpace:** tem dwindle, PiP programável e barra próprios, sem desligar o SIP.
- **Option como SUPER:** o Command brigaria com copiar, colar, fechar aba etc. Só o **esquerdo**, para o direito continuar
  digitando caracteres especiais.
- **Atalhos de fábrica desligados** (`hotkeys = {}`): tudo vem do `init.luau`, sem conflito.
- **`SUPER + SHIFT + setas` usa `moveColumn`:** o `move` do OmniWM empilharia as janelas em abas.
- **PiP fixado = scratchpad 10:** é o único que acompanha a troca de workspace. Ao soltar, a janela volta ao layout.
- **Launcher em fzf, no terminal suspenso do OmniWM:** o rofi não roda no macOS. Assim os scripts são os mesmos do Arch; `launcher/bin/`
  só imita os comandos do Linux que eles chamam (`hyprctl`, `cliphist`, `wl-copy`, `setsid`, `ghostty -e`). Uma janela flutuante do Ghostty
  empurrava as vizinhas ao abrir. O `zsh/.zshrc` troca o shell desse terminal pelo launcher.
- **Área de transferência pelo histórico do OmniWM** (`clipboard.historyEnabled`): evita mais um programa vigiando as cópias. Fica só no Mac,
  em `~/.local/state/omniwm`, **sem criptografia** e legível só pelo seu usuário. O que gerenciadores de senha marcam como secreto não entra; uma senha
  copiada de outro lugar entra. Apagar desliga o histórico por ~3 s (o que for copiado nesse intervalo não é guardado).
- **Ghostty pelo Raycast/Spotlight:** abra **Ghostty Nova Janela** (o `install.sh` cria em `~/Applications`). O app Ghostty só ativa a
  janela que já existe; na aba Apps do launcher, "Ghostty" já abre uma nova.
- **Rastro do cursor só enquanto você digita:** com um shader, o Ghostty redesenha a janela em foco sem parar (~50% de um núcleo, somando o
  desenho da tela) e não tem opção para evitar isso. O `medir-programas` pausa a animação após 4 s sem teclar nem clicar (~3%) e a religa na
  primeira tecla, gravando `~/.cache/ghostty-rastro.conf` e mandando o Ghostty reler a configuração. Sem o OmniWM aberto, anima sempre.
  Na pausa, `cursor-text = #000000` avisa o shader para não desenhar nada; sem isso, um pedaço do rastro ficava ~0,6 s parado na tela
  quando um programa movia o cursor sozinho.
- **Sem Raycast:** apps, clipboard, busca e bloqueio estão no launcher.
- **Sem SketchyBar:** na época havia um bug aberto com notch + barra de menus oculta no macOS 27.2.
- **Início por LaunchAgent, não pelo "Start at Login" do app:** fica versionado. Use só um dos dois. Ele abre ~3 s depois do login;
  antes da senha não dá, porque o macOS só abre apps do usuário com a sessão iniciada.
- **Aviso "foi baixado da internet":** depois de confirmado, não volta nos próximos logins. Pode aparecer de novo quando o Homebrew instalar
  uma versão nova.

## Notch

- Na barra, nada fica atrás dele: CPU/memória/temperatura/GPU param à esquerda e o resto começa à direita.
- Quando falta espaço, somem primeiro os últimos da lista `priority`.
- As janelas começam abaixo da barra (`gaps.outer.top = 41`: barra de menus de 33 + 8 de folga) e o `SUPER + V` também para nela.

## Painéis da barra

Os painéis abrem ao passar o mouse, como os tooltips da Waybar (`omniwm/shell/terminal/lib/preview.luau`). No clima, Wi-Fi,
Bluetooth e bateria, o clique troca o resumo pelo painel completo; no volume e no brilho, o botão direito. Nos apps, a prévia é a do
próprio OmniWM (`hoverPreviewsEnabled`). A lista "Quem está usando" e o IP vêm de `launcher/bin/medir-programas`, que o
`init.luau` inicia: ele só mede com o mouse na altura da barra, termina junto com o OmniWM e recomeça sozinho se for
editado ou cair. O nome da rede só aparece se o OmniWM tiver a permissão de Localização.
Para conferir os números:
`medir-programas cpu` ou `medir-programas gpu`. O clock da GPU não aparece porque o macOS só o informa com `sudo`.

**Menus** (`lib/menu.luau`): escolher uma opção executa e fecha. Toda lista de ações nova deve usar `menu.option` ou `menu.choose`; controles
que se ajustam várias vezes (volume, brilho, redes) continuam abertos.

**Modo de energia** (painel da bateria): vale só para a fonte em uso, bateria ou tomada, e para o Mac todo, não só para este usuário. O
macOS exige um administrador, então cada troca abre a janela de senha dele. Para dispensar a senha, rode uma vez
`~/dotfiles/macos/launcher/bin/modo-energia --sem-senha`: cria uma regra em `/etc/sudoers.d` que libera só essas trocas, só para o seu
usuário (`--com-senha` desfaz). O `install.sh` não faz isso sozinho.

## Limites em relação ao Arch

- Sem blur, sem borda em janela inativa e cantos no padrão do macOS.
- Sem pseudo-tile e `SUPER + scroll`. O tray só mostra programas com ícone no Dock; os que vivem apenas na barra de menus não aparecem.
- **Steam:** a janela é de um programa auxiliar e tem botões próprios, que o macOS não reconhece. O `SUPER + C` clica no vermelho dela (`bin/programa close`).
  Se um dia parar de fechar, a Steam mudou o botão de lugar.
- A tela cheia nativa (`SUPER + SHIFT + F`, botão verde, vídeo no navegador) cria uma mesa temporária.
- Alguns programas têm largura mínima, e a divisão ao lado deles não fica meio a meio: Ajustes, Steam (1010 pontos; a tela tem 1512) e Discord
  (800; eram 940, o `install.sh` diminui no `settings.json` dele, e abaixo de 800 ele mesmo não deixa).
- A barra cobre os menus do app: use `SUPER + SHIFT + M`.
- O clima envia o nome da cidade ao Open-Meteo.

## Problemas

| Sintoma | O que fazer |
|---|---|
| A troca de workspace anima e "volta" | Há mais de uma mesa: F3 e feche as extras |
| Nenhum atalho funciona | Confira Monitoramento de Entrada. Em campo de senha o macOS bloqueia atalhos de propósito |
| Atalhos pararam depois de editar | Há erro no `init.luau`: veja o aviso na tela ou o log abaixo |
| O launcher abre um shell comum | Rode `./macos/install.sh` (link e `qalc`) e reabra o OmniWM |
| O launcher não lê Documentos, Mesa ou Downloads | Permita o OmniWM em Ajustes > Privacidade e Segurança > Arquivos e Pastas |
| Barra sem ícones | Rode `./macos/install.sh` (copia as fontes) e reabra o OmniWM |
| Um app não entra no layout | Veja o `mode` em `omniwmctl query windows` e crie uma regra |

```bash
./verify.sh                        # links da instalação
omniwmctl query shell-widgets      # erros da barra
omniwmctl query windows            # janelas gerenciadas (o "hyprctl clients")
/usr/bin/log show --last 10m --predicate 'subsystem == "com.barut.OmniWM" AND messageType >= 16'
```

## Atualizar e remover

```bash
brew upgrade --cask omniwm                                 # atualizar

rm ~/Library/LaunchAgents/com.dotfiles.omniwm.plist        # não abrir mais no login (o install.sh recria)
brew uninstall --cask omniwm                               # remover o app
rm -r ~/.config/omniwm ~/.local/state/omniwm               # links e estado; os dotfiles ficam
```

Ao sair do OmniWM, as janelas ficam onde estão e a barra de menus do macOS volta.
