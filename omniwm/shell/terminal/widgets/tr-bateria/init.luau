local bar = require("../lib/bar")
local preview = require("../lib/preview")
local battery = require("../lib/battery")

function render(ctx)
    local level, charging, power = ctx.data.battery, ctx.data.charging, ctx.data.power
    if not level then return bar.empty() end
    local plugged = power and power.source == "ac" and not charging
    local icon = if charging then "\u{F0E7}" elseif plugged then "\u{F1E6}"
        elseif level >= 80 then "\u{F240}" elseif level >= 60 then "\u{F241}" elseif level >= 40 then "\u{F242}"
        elseif level >= 20 then "\u{F243}" else "\u{F244}"
    return preview.item(ctx, "tr-bateria", bar.label(icon, math.round(level) .. "%"), { side = 4, onClick = preview.full,
        color = if charging then "success" elseif plugged then nil elseif level <= 15 then "error"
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
    add("Perfil", if power.lowPower then "Economia" else "Normal")
    add("Consumo", power.watts and string.format("%.1f W", math.abs(power.watts)))
    add("Temperatura", power.temperature and math.round(power.temperature) .. "°")
    add("Saúde", power.health and math.round(power.health) .. "%")
    add("Ciclos", power.cycles and tostring(power.cycles))
    return lines
end

function popout(ctx) return preview.popout(ctx, battery.popout, summary) end
