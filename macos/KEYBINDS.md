# ⌨️ Atalhos — Arch ↔ Mac

`SUPER` é o **Option esquerdo**. O direito fica livre para caracteres especiais. Para trocar, mude `SUPER` no [`omniwm/init.luau`](../omniwm/init.luau)
(e, para o mouse, `mouseMoveModifier` / `mouseResizeModifier` no `omniwm/settings.luau`).
No Arch, a lista completa está em [`arch/KEYBINDS.md`](../arch/KEYBINDS.md).

## Iguais

| Atalho | Ação |
|---|---|
| `SUPER + Q` / `C` | Terminal / fechar janela |
| `SUPER + V` ou `F` | Tela cheia (a barra continua visível) |
| `SUPER + SHIFT + Espaço` | Flutuar / devolver ao layout |
| `SUPER + J` | Alternar a direção do split |
| `SUPER + setas` / `SHIFT + setas` | Mover o foco / mover a janela |
| `SUPER + 1..0` / `SHIFT + 1..0` | Ir para a workspace / levar a janela |
| `SUPER + S` / `SHIFT + S` | Mostrar o scratchpad / mandar a janela para ele |
| `SUPER + O` / `SHIFT + O` / `CTRL + O` | PiP / próximo canto / fixar em todas as workspaces |
| `SUPER + botão esquerdo` / `direito` | Arrastar / redimensionar janela |
| No trackpad, para redimensionar | `SUPER` + pressionar com **dois dedos** e arrastar sem soltar; ou arrastar a borda entre as janelas, sem `SUPER` |
| 3 dedos para os lados | Trocar de workspace |
| `SUPER + Y` | Yazi |
| `SUPER + Espaço` | Launcher, na aba Apps (ver [Launcher](#launcher)) |
| `SUPER + =` / `T` / `SHIFT + E` / `SHIFT + V` | Calculadora dev / tradutor / navegar entre pastas / área de transferência |
| `SUPER + SHIFT + P` / `CTRL + P` | Print de região / tela cheia (salva e copia, sem o Satty) |

## Mesma tecla, outro programa

| Atalho | Arch | Mac |
|---|---|---|
| `SUPER + E` | Thunar | Finder |
| `SUPER + L` | hyprlock | tela de bloqueio do macOS |
| `SUPER + M` | mixer por programa (até 150%) | volume por programa, no painel da barra (até 100%): `← →` ajusta, `↑ ↓` escolhe, `Enter` silencia, `Esc` fecha |
| `SUPER + W` / `,` | menus próprios | Ajustes de Imagem de Fundo / Ajustes |
| `SUPER + SHIFT + F` | igual ao `SUPER + F` | tela cheia nativa (cria uma mesa temporária) |

## Tecla diferente

O `ALT` do Arch já é o `SUPER` aqui, então virou `CTRL`.

| Ação | Arch | Mac |
|---|---|---|
| PiP: ajuste fino | `SUPER + ALT + setas` | `SUPER + CTRL + setas` |
| PiP: tamanho | `SUPER + ALT + =` / `-` | `SUPER + CTRL + =` / `-` |
| Print de janela | `SUPER + ALT + P` | `SUPER + CTRL + SHIFT + P` e clique nela |

## Só no Mac

| Atalho | Ação |
|---|---|
| `SUPER + .` | **Menu** com todas as funções e seus atalhos: digite ou use as setas e Enter |
| `SUPER + R` | Launcher, na última aba usada |
| `SUPER + Tab` | Visão geral das workspaces |
| `SUPER + SHIFT + M` | Menus do app (Arquivo, Editar...) no ponteiro: a barra cobre a do macOS. No Arch, espelha o monitor |

## Sem equivalente

`SUPER + P` (pseudo-tile), `SUPER + N` (notificações), `SUPER + scroll`, `SUPER + SHIFT + R` (recarrega sozinho) e
`SUPER + CTRL + ALT + R` (reset de vídeo). Também não há blur nem borda nas janelas inativas.

## Launcher

As abas do rofi, com os **mesmos scripts** do Arch (`rofi/scripts/`). `Tab` / `Shift + Tab` trocam de aba; `Esc`, clicar fora ou
repetir o atalho fecha. `Ctrl + J/K` andam pela lista e `Ctrl + D/U` pulam meia página.

| Aba | O que faz |
|---|---|
| **Apps** | Enter abre · os mais usados primeiro · acha pelo nome em português ou inglês |
| **Arquivos** | Enter entra na pasta ou abre o arquivo · `←` pasta acima · `Ctrl + O` abrir com... (Neovim, VS Code, Finder, copiar caminho) · `Ctrl + T` ocultos |
| **Comandos** | Ações do sistema · `>comando` roda em segundo plano · `>t comando` abre no terminal · guarda os recentes |
| **Janelas** | App, PID, memória e workspace · Enter foca · `filtro >close`, `>term`, `>kill`, `>kill!` ou `>kill PID` |
| **Calculadora** | `nome = expr`, `round(x, 2)`, tudo do `qalc` · Enter calcula e copia · `rm nome`, `clear`, `clear vars` · `Ctrl + X` apaga a linha |
| **Tradutor** | Enter traduz para PT e EN (usa a internet) · `↑↓` e Enter copiam · `>clear` limpa o histórico |
| **Copiados** | Textos e imagens copiados, com a imagem ou o texto inteiro ao lado (`Shift + ↑/↓` rola) · Enter copia de volta e `Cmd + V` cola · `Ctrl + X` apaga o item · `>clear` apaga tudo · `>del texto` |

Diferenças do rofi: o `>` roda com **Enter** (o fzf não reconhece `Ctrl + Enter`), na calculadora e no tradutor o texto vale sem `>`, e Enter
sem texto usa a linha selecionada. ⚠️ No Mac, todas as janelas de um app são
**um processo só**: `>kill ghostty` fecha o Ghostty inteiro; para uma janela, use `>close`.

## Cliques na barra

Passar o mouse mostra um resumo em todos os módulos, menos workspaces, relógio e energia; nos apps, a prévia da janela.

| Onde | Ação |
|---|---|
| Workspace | Vai até ela · **scroll:** anterior/próxima · dá para soltar uma janela em cima |
| App aberto (ícone) | Foca a janela, mesmo em outra workspace · **direito:** ir, fechar a janela ou encerrar o programa |
| App com um ponto embaixo | Está aberto sem janela (Discord, Steam…), como no tray do Arch: clique abre · **direito:** abrir ou encerrar |
| Spotify | Abre · **direito:** play/pause |
| CPU, memória, temperatura, GPU | Abre o `btop` (o resumo traz núcleos, swap, disco, ventoinhas e os programas que mais usam) |
| Brilho | Ajustes de Telas · **direito:** controle deslizante, um por tela · **scroll:** ajusta |
| Volume | Muta · **direito:** painel de saída e volume · **scroll:** ±5% |
| Bluetooth | Lista de aparelhos: clique num deles para conectar ou desconectar |
| Clima, Wi-Fi | Painel completo; outro clique fecha |
| Bateria | Painel com os modos de energia: automático, economia e alto desempenho. Fica **laranja** com a economia ligada |
| Relógio | Calendário |
| Energia | Bloquear, sair, suspender (bloqueia antes), reiniciar, desligar |
