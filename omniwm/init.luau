--!strict
-- OmniWM (so no macOS): atalhos do Hyprland, PiP e regras de janela. Equivale aos hl.bind do hypr/hyprland.lua.
local wm = omniwm
local cmd, act = wm.cmd, wm.act

-- SUPER = Option ESQUERDO. O direito fica livre para digitar caracteres especiais e para o Alt do terminal.
-- Para usar outra tecla, troque so esta linha (ex.: "Left Command"). O arrastar com o mouse fica no
-- settings.luau (gestures.mouseMoveModifier / mouseResizeModifier).
local SUPER = "Left Option"

local function bind(keys: string, action: ConfigAction)
    wm.keymap.set(SUPER .. "+" .. keys, action)
end
local function openUrl(url: string): ConfigAction
    return act.launch({ "/usr/bin/open", url })
end
local function shell(script: string): ConfigAction
    return act.launch({ "/bin/sh", "-c", script })
end

-- ---------------------------------------------------------------------------
-- Programas
-- ---------------------------------------------------------------------------
-- macos/launcher: abas do rofi no terminal suspenso, e os comandos de apoio em bin/
local LAUNCHER = "~/.config/omniwm/launcher/"
local function launcher(tab: string): ConfigAction
    return shell(LAUNCHER .. "launcher --open " .. tab)
end
local function running(program: string): { string }       -- janela que fecha quando o programa termina
    return { "/bin/sh", "-c", LAUNCHER .. "bin/ghostty -e " .. program }
end
bind("Q", shell("exec osascript " .. LAUNCHER .. "ghostty-nova-janela.applescript"))
bind("Y", act.launch(running("yazi")))
bind("E", act.launch({ "/usr/bin/open", "-a", "Finder", "." }))
bind("Space", launcher("apps"))                          -- apps
bind("Period", launcher("menu"))                         -- menu com todas as funcoes
bind("R", launcher(""))                                  -- launcher na ultima aba usada (Tab troca)
bind("Equal", launcher("calc"))                          -- calculadora dev
bind("T", launcher("trans"))                             -- tradutor PT/EN
bind("Shift+E", launcher("files"))                       -- navegar entre pastas
bind("Shift+V", launcher("clip"))                        -- area de transferencia
bind("L", shell(LAUNCHER .. "bin/bloquear-tela"))
bind("W", openUrl("x-apple.systempreferences:com.apple.Wallpaper-Settings.extension"))
bind("Comma", act.openApp("com.apple.systempreferences"))

-- Volume por programa (o rofi-mixer.py do Arch): painel da barra (widgets/tr-volume) comandado por um modo de teclado (submap), que
-- so existe enquanto ele esta aberto. Sai com Esc (do OmniWM), M, clique fora ou sozinho, para nao prender as setas e o Enter.
local MIXER_IDLE = 8                                     -- segundos sem tecla ate fechar
local mixerMode, mixerOpen, mixerTurn = wm.keymap.mode("mixer"), false, 0
local function mixer(value: string) wm.dispatch("shell", "trigger", "tr-volume", "mixer", value) end
local function closeMixer() wm.dispatch(cmd.exitKeyboardMode()) end
local function keepMixer()
    mixerTurn += 1
    local turn = mixerTurn
    wm.timer({ afterSeconds = MIXER_IDLE }, function() if mixerOpen and turn == mixerTurn then closeMixer() end end)
end
-- um clique fora fecha o painel sem avisar: enquanto o modo dura, o painel confere e, se ja fechou, sai do modo
local function watchMixer()
    wm.timer({ afterSeconds = 1 }, function() if mixerOpen then mixer("check"); watchMixer() end end)
end
bind("M", mixerMode)
wm.on("keybinds.submap", function(event)
    if event.name == "mixer" then
        mixerOpen = true
        mixer("open")
        keepMixer()
        watchMixer()
    elseif mixerOpen then
        mixerOpen = false
        mixer("close")
    end
end)
for key, item in { ["Up Arrow"] = { "up", "programa anterior" }, ["Down Arrow"] = { "down", "próximo programa" },
    ["Left Arrow"] = { "left", "diminui" }, ["Right Arrow"] = { "right", "aumenta" }, Return = { "mute", "silencia" } } do
    wm.keymap.set(key, function() mixer(item[1]); keepMixer() end, { mode = "mixer", label = item[2], repeatWhileHeld = item[1] ~= "mute" })
end
wm.keymap.set("M", closeMixer, { mode = "mixer", label = "fecha" })

-- usados pelos cliques da barra (shell/terminal/widgets) e tambem visiveis na paleta de comandos
wm.command("Monitor do sistema", function() wm.launch(running("btop")) end, { fromWidgets = true })
-- "open" tambem recria a janela quando o Spotify toca com ela fechada; openApp e "media open" so ativam o programa
wm.command("Abrir Spotify", function() wm.launch({ "/usr/bin/open", "-b", "com.spotify.client" }) end, { fromWidgets = true })
wm.command("Programa da barra", function() wm.launch({ "/bin/sh", "-c", "exec " .. LAUNCHER .. "bin/programa" }) end, { fromWidgets = true })
-- programas abertos, para a barra mostrar tambem os que estao sem janela (widgets/tr-apps)
local function listApps() wm.launch({ "/bin/sh", "-c", "exec " .. LAUNCHER .. "bin/programa list" }) end
wm.timer({ afterSeconds = 2 }, listApps)
wm.on("app.launched", listApps)
wm.on("app.quit", listApps)
wm.on("app.hidden", listApps)
wm.on("app.shown", listApps)
wm.command("Conectar Bluetooth da barra", function() wm.launch({ "/bin/sh", "-c", "exec " .. LAUNCHER .. "bin/bluetooth" }) end, { fromWidgets = true })
wm.command("Suspender", function() wm.launch({ "/bin/sh", "-c", "exec " .. LAUNCHER .. "bin/suspender" }) end, { fromWidgets = true })
for mode, name in { [0] = "Automático", "Economia", "Alto desempenho" } do     -- painel da bateria
    wm.command("Modo de energia: " .. name, function()
        wm.launch({ "/bin/sh", "-c", "exec " .. LAUNCHER .. "bin/modo-energia " .. mode })
    end, { fromWidgets = true })
end
-- Programas que mais usam CPU e GPU, para os paineis da barra. Fica uma copia so, que termina junto com o OmniWM: as
-- chamadas repetidas saem na hora e servem para ela voltar se cair. (Durante a carga deste arquivo nao da para iniciar programas.)
local function meter() wm.launch({ "/bin/sh", "-c", "exec " .. LAUNCHER .. "bin/medir-programas" }) end
wm.timer({ afterSeconds = 1 }, meter)
wm.timer({ everySeconds = 60 }, meter)

-- Prints: ~/Pictures/Screenshots + area de transferencia (Esc cancela)
local function shot(mode: string): ConfigAction
    return shell(LAUNCHER .. "bin/print-tela " .. mode)
end
bind("Shift+P", shot("region"))              -- regiao
bind("Control+P", shot("full"))            -- tela cheia
bind("Control+Shift+P", shot("window"))    -- janela: clique nela (no Hyprland e SUPER+ALT+P)

-- ---------------------------------------------------------------------------
-- Janelas
-- ---------------------------------------------------------------------------
-- a Steam desenha os proprios botoes e o macOS nao sabe fecha-la: o bin/programa clica no vermelho
local STEAM = "com.valvesoftware.steam.helper"
wm.keymap.set(SUPER .. "+C", function(ctx: ConfigContext)
    for _, window in ctx.windows or {} do
        if window.id == ctx.windowId and window.bundleId == STEAM then
            wm.launch({ "/bin/sh", "-c", "exec " .. LAUNCHER .. "bin/programa close " .. STEAM })
            return
        end
    end
    wm.dispatch(cmd.closeFocusedWindow())
end, { reads = { "windows" } })
bind("V", cmd.toggleFullscreen())
bind("F", cmd.toggleFullscreen())
bind("Shift+F", cmd.toggleNativeFullscreen())      -- tela cheia do macOS (cobre tambem a barra de menus)
bind("Shift+Space", cmd.toggleFocusedWindowFloating())
bind("J", cmd.toggleSplit())
bind("Shift+M", cmd.openMenuAnywhere())            -- extra: menus do app no ponteiro (a barra cobre a do macOS)
bind("Tab", cmd.toggleOverview())                  -- extra: visao geral das workspaces

for key, dir in { ["Left Arrow"] = "left", ["Right Arrow"] = "right", ["Up Arrow"] = "up", ["Down Arrow"] = "down" } do
    bind(key, cmd.focus(dir :: any))
    bind("Shift+" .. key, cmd.moveColumn(dir :: any))   -- troca de lugar; cmd.move() empilharia em abas
end

-- ---------------------------------------------------------------------------
-- Workspaces 1-10 e scratchpad
-- ---------------------------------------------------------------------------
for i = 1, 10 do
    local key = tostring(i % 10)                   -- a 10 fica no 0
    bind(key, cmd.switchWorkspace(i))
    bind("Shift+" .. key, cmd.moveToWorkspace(i))
end
bind("S", cmd.scratchpad("toggle", 1))
bind("Shift+S", cmd.scratchpad("assign", 1))

-- ---------------------------------------------------------------------------
-- PiP para qualquer janela (porte do hypr/scripts/pip.sh). Aqui o y cresce para CIMA.
-- No Hyprland o ajuste fino e SUPER+ALT; aqui o SUPER ja e o Option, entao virou SUPER+CTRL.
-- ---------------------------------------------------------------------------
local MARGIN = 20       -- folga ate as bordas
local FRACTION = 0.28   -- largura inicial (16:9)
local PIN_SLOT = 10     -- scratchpad que acompanha as trocas de workspace = "pin"
local NEXT: { [string]: string } = { tr = "br", br = "bl", bl = "tl", tl = "tr" }
type Pip = { corner: string, width: number }
local pips: { [string]: Pip } = {}
local READS: { ConfigRead } = { "windows", "monitors", "frames", "details" }

-- janela em foco e a area util do monitor dela
local function current(ctx: ConfigContext): (ConfigWindowRow?, ConfigRect?)
    if not ctx.windows or not ctx.monitors then return nil, nil end
    for _, window in ctx.windows do
        if window.id == ctx.windowId then
            for _, monitor in ctx.monitors do
                if monitor.id == window.monitor then return window, monitor.workingFrame end
            end
        end
    end
    return nil, nil
end

local function place(id: string, area: ConfigRect, pip: Pip)
    local w, h = pip.width, pip.width * 9 / 16
    local left, top = pip.corner:sub(2, 2) == "l", pip.corner:sub(1, 1) == "t"
    wm.dispatch("window", "set-floating-frame", id, {
        x = if left then area.x + MARGIN else area.x + area.width - w - MARGIN,
        y = if top then area.y + area.height - h - MARGIN else area.y + MARGIN,
        width = w,
        height = h,
    })
    pips[id] = pip
end

local function pipBind(keys: string, fn: (ConfigWindowRow, ConfigRect) -> (), repeating: boolean?)
    wm.keymap.set(SUPER .. "+" .. keys, function(ctx: ConfigContext)
        local window, area = current(ctx)
        if window and area then fn(window, area) end
    end, { reads = READS, repeatWhileHeld = repeating == true })
end

pipBind("O", function(window, area)                    -- liga/desliga
    if pips[window.id] then
        pips[window.id] = nil
        if window.scratchpadSlot == PIN_SLOT then
            wm.dispatch("window", "assign-to-scratchpad", window.id, PIN_SLOT)   -- solta e volta ao tiling
        elseif window.floating then
            wm.dispatch("window", "toggle-floating", window.id)
        end
        return
    end
    if not window.floating then wm.dispatch("window", "toggle-floating", window.id) end
    place(window.id, area, { corner = "br", width = area.width * FRACTION })
end)

pipBind("Shift+O", function(window, area)              -- proximo canto (horario)
    local pip = pips[window.id]
    if pip then place(window.id, area, { corner = NEXT[pip.corner], width = pip.width }) end
end)

pipBind("Control+O", function(window)                  -- fixa em todas as workspaces / solta
    if not window.floating then return end
    wm.dispatch("window", "assign-to-scratchpad", window.id, PIN_SLOT)
    if window.scratchpadSlot == PIN_SLOT then
        pips[window.id] = nil                          -- ao soltar, o OmniWM devolve a janela ao tiling
    else
        wm.dispatch(cmd.scratchpad("toggle", PIN_SLOT))
    end
end)

local function nudge(keys: string, dx: number, dy: number)
    pipBind(keys, function(window, area)
        local f = window.frame
        if not window.floating or not f then return end
        wm.dispatch("window", "set-floating-frame", window.id, {
            x = math.max(area.x, math.min(f.x + dx, area.x + area.width - f.width)),
            y = math.max(area.y, math.min(f.y + dy, area.y + area.height - f.height)),
        })
    end, true)
end
nudge("Control+Left Arrow", -40, 0)
nudge("Control+Right Arrow", 40, 0)
nudge("Control+Up Arrow", 0, 40)
nudge("Control+Down Arrow", 0, -40)

local function resize(keys: string, factor: number)
    pipBind(keys, function(window, area)
        local pip, f = pips[window.id], window.frame
        if not pip or not f then return end
        -- canto mais proximo de onde a janela esta agora
        local v = if f.y + f.height / 2 > area.y + area.height / 2 then "t" else "b"
        local h = if f.x + f.width / 2 < area.x + area.width / 2 then "l" else "r"
        place(window.id, area, { corner = v .. h, width = math.max(240, math.min(pip.width * factor, area.width * 0.8)) })
    end)
end
resize("Control+Equal", 1.15)
resize("Control+Minus", 1 / 1.15)

wm.on("window.close", function(e: ConfigWindowEdge)
    pips[e.id] = nil
end)

-- ---------------------------------------------------------------------------
-- Regras: o que ja abre flutuando
-- ---------------------------------------------------------------------------
wm.rule({ titleRegex = "^Picture[- ]in[- ][Pp]icture$", layout = "float" })
wm.rule({ bundleId = "com.apple.calculator", layout = "float" })            -- tamanho fixo
wm.rule({ bundleId = "com.apple.systempreferences", layout = "tile" })      -- Ajustes entra no layout
