local bar = require("../lib/bar")
local preview = require("../lib/preview")
local battery = require("../lib/battery")
local look = require("../lib/look")
local menu = require("../lib/menu")
local SAVING = "#FF9F0A"                               -- laranja do macOS: economia de energia ligada
local MODES = { { 0, "Automático" }, { 1, "Economia" }, { 2, "Alto desempenho" } }

-- O OmniWM so informa a economia, na hora. O alto desempenho vem do launcher/bin/modo-energia (na troca e quando o mouse
-- chega na barra).
local function mode(ctx): number
    if ctx.data.power and ctx.data.power.lowPower then return 1 end
    return if ctx.state.mode == 2 then 2 else 0
end

function trigger(ctx, event)
    if event.name == "modo" then ctx.state.mode = tonumber(event.value) end
end

function render(ctx)
    local level, charging, power = ctx.data.battery, ctx.data.charging, ctx.data.power
    if not level then return bar.empty() end
    local plugged = power and power.source == "ac" and not charging
    local icon = if charging then "\u{F0E7}" elseif plugged then "\u{F1E6}"
        elseif level >= 80 then "\u{F240}" elseif level >= 60 then "\u{F241}" elseif level >= 40 then "\u{F242}"
        elseif level >= 20 then "\u{F243}" else "\u{F244}"
    return preview.item(ctx, "tr-bateria", bar.label(icon, math.round(level) .. "%"), { side = 4, onClick = preview.full,
        color = if mode(ctx) == 1 then SAVING elseif charging then "success" elseif plugged then nil elseif level <= 15 then "error"
            elseif level <= 30 then "accent" else nil })
end

local function duration(minutes: number): string
    minutes = math.round(minutes)
    return if minutes >= 60 then string.format("%dh%02d", minutes // 60, minutes % 60) else minutes .. "min"
end

local function summary(ctx)
    local power, charging = ctx.data.power, ctx.data.charging
    local lines = { { "Bateria", math.round(ctx.data.battery or 0) .. "%", title = true } }
    local function add(label: string, value: string?) if value then lines[#lines + 1] = { label, value } end end
    if not power then return lines end
    if charging then
        add("Carregando", if power.full then duration(power.full) .. " até cheia" else "calculando…")
    elseif power.source == "ac" then
        add("Na tomada", if power.charged then "cheia" else "sem carregar")
    else
        add("Restante", if power.remaining then duration(power.remaining) else "calculando…")
    end
    add("Modo", MODES[mode(ctx) + 1][2])
    add("Consumo", power.watts and string.format("%.1f W", math.abs(power.watts)))
    add("Temperatura", power.temperature and math.round(power.temperature) .. "°")
    add("Saúde", power.health and math.round(power.health) .. "%")
    add("Ciclos", power.cycles and tostring(power.cycles))
    return lines
end

local function full(ctx)
    local width, current, power = look.width, mode(ctx), ctx.data.power
    local group = { w = width, gap = 2, look.heading("Modo de energia " .. (if power and power.source == "ac" then "na tomada" else "na bateria")) }
    for _, option in MODES do
        local active = option[1] == current
        group[#group + 1] = ui.row{ key = option[2], w = width - 24, h = 28, pad = 6, gap = 8, radius = 2, hover = look.hover,
            onClick = menu.choose("tr-bateria", function() if not active then omniwm.invokeFlexCommand("Modo de energia: " .. option[2]) end end),
            look.text{ text = option[2], size = 13, grow = 1, weight = if active then "semibold" else "medium",
                color = if not active then "secondaryForeground" elseif current == 1 then SAVING else "accent" },
            if active then look.glyph{ name = "checkmark", w = 14, h = 14, color = if current == 1 then SAVING else "accent" } else nil }
    end
    return look.panel(ctx, { w = width + 28, look.group(group), battery.content(ctx, width) })
end

function popout(ctx) return preview.popout(ctx, full, summary) end
