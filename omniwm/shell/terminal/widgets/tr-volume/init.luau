local bar = require("../lib/bar")
local preview = require("../lib/preview")
local audio = require("../lib/audio")
local look = require("../lib/look")

function render(ctx)
    local volume = ctx.data.volume or 0
    local muted = ctx.data.muted or volume == 0
    local icon = if muted or volume < 34 then "\u{F026}" elseif volume < 67 then "\u{F027}" else "\u{F028}"
    return preview.item(ctx, "tr-volume", bar.label(icon, (if muted then 0 else math.round(volume)) .. "%"), { side = 4,
        color = if muted then "mutedForeground" else nil, onClick = "volume mute", onRightClick = preview.full,
        onScroll = function(c, event) audio.scroll(c, event, 5) end })
end

local function full(ctx)
    return look.panel(ctx, { w = look.width + 28, audio.content(ctx, nil, audio.model(ctx)) })
end

local function summary(ctx)
    local lines = { { "Volume", if ctx.data.muted then "mudo" else math.round(ctx.data.volume or 0) .. "%", title = true } }
    for _, output in ctx.data.outputs or {} do
        if output.default then lines[#lines + 1] = output.name end
    end
    for _, line in { "", { "Clique", "liga e desliga o som" }, { "Botão direito", "saídas e apps" },
        { "Scroll", "aumenta e diminui" } } do lines[#lines + 1] = line end
    return lines
end

-- SUPER + M: volume por programa pelo teclado, como o rofi-mixer.py do Arch. O painel nao recebe o teclado: quem le as teclas e
-- o modo "mixer" do init.luau, que as manda para ca (trigger). Quando ele fecha, sai do modo (check).
local STEP = 5
local NAME, BAR = 128, 160       -- larguras do nome e do controle

local function mixerRows(ctx)
    local data, rows = ctx.data, {}
    rows[1] = { id = "geral", name = "Volume geral", volume = data.volume or 0, muted = data.muted == true, command = "volume" }
    for _, app in (data.audioApps or {}).apps or {} do
        if app.playing or app.muted or app.volume < 100 then
            rows[#rows + 1] = { id = app.id, name = app.name, volume = app.volume, muted = app.muted, command = "volume app " .. app.id }
        end
    end
    return rows
end

-- linha selecionada; se o programa dela sumiu, volta para a primeira
local function selected(ctx, rows): number
    for index, row in rows do if row.id == ctx.state.row then return index end end
    return 1
end

local function mixerKey(ctx, key: string)
    local rows = mixerRows(ctx)
    local at = selected(ctx, rows)
    local row = rows[at]
    if key == "up" or key == "down" then
        at += if key == "down" then 1 else -1
        ctx.state.row = rows[(at - 1) % #rows + 1].id
    elseif key == "left" or key == "right" then
        omniwm.run(string.format("%s set %d", row.command, math.clamp(math.round(row.volume) + (if key == "right" then STEP else -STEP), 0, 100)))
        if row.muted and key == "right" then omniwm.run(row.command .. " mute") end
    elseif key == "mute" then
        omniwm.run(row.command .. " mute")
    end
end

local function mixer(ctx)
    ctx.state.pong = ctx.state.ping
    local width, audioApps = NAME + BAR + 92, ctx.data.audioApps
    local rows = mixerRows(ctx)
    local at = selected(ctx, rows)
    local column = { w = width + 28, gap = 4, bar.text("Volume por programa", "accent", { weight = "semibold" }) }
    for index, row in rows do
        column[#column + 1] = ui.row{ key = row.id, w = width, h = 30, gap = 8, radius = 2, fill = if index == at then "highestSurface" else nil,
            bar.space(6), bar.text(row.name, if index == at then "accent" else nil, { w = NAME, maxWidth = NAME }),
            ui.slider{ key = "nivel-" .. row.id, value = row.volume / 100, w = BAR, h = 14, color = if row.muted then "mutedForeground" else "accent",
                onChange = function(_, event)
                    if event.value then omniwm.run(string.format("%s set %d", row.command, math.round(event.value * 100))) end
                end },
            bar.text(if row.muted then "mudo" else math.round(row.volume) .. "%", if row.muted then "mutedForeground" else nil) }
    end
    if audioApps and audioApps.access ~= "granted" then
        column[#column + 1] = ui.row{ w = width, h = 30, radius = 2, hover = "highestSurface", onClick = "volume permission",
            bar.space(6), bar.text("Permitir volume por programa…", "secondaryForeground") }
    elseif #rows == 1 then
        column[#column + 1] = bar.text("nenhum programa tocando som agora", "mutedForeground")
    end
    return look.panel(ctx, column)
end

function trigger(ctx, event)
    if event.name ~= "mixer" then return end
    local state = ctx.state
    state.id = "tr-volume"
    if event.value == "open" then
        state.mixer, state.row = true, "geral"
        preview.show(ctx)
    elseif event.value == "close" then
        preview.hide(ctx)
        omniwm.after(0.3, function() state.mixer = nil end)      -- o mouse volta a abrir o resumo e o painel de saidas
    else
        preview.check(ctx, function(open)
            if not open then
                state.mixer = nil
                omniwm.run("exit-keyboard-mode")
            elseif event.value ~= "check" then
                mixerKey(ctx, event.value or "")
            end
        end)
    end
end

function popout(ctx)
    if ctx.state.mixer then return mixer(ctx) end
    return preview.popout(ctx, full, summary)
end
