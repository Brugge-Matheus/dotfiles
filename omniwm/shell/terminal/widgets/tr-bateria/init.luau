local bar = require("../lib/bar")
local battery = require("../lib/battery")

function render(ctx)
    local level, charging, power = ctx.data.battery, ctx.data.charging, ctx.data.power
    if not level then return bar.empty() end
    local plugged = power and power.source == "ac" and not charging
    local icon = if charging then "\u{F0E7}" elseif plugged then "\u{F1E6}"
        elseif level >= 80 then "\u{F240}" elseif level >= 60 then "\u{F241}" elseif level >= 40 then "\u{F242}"
        elseif level >= 20 then "\u{F243}" else "\u{F244}"
    return bar.item(bar.label(icon, math.round(level) .. "%"), { side = 4, help = "Bateria", onClick = ui.popout,
        color = if charging then "success" elseif plugged then nil elseif level <= 15 then "error"
            elseif level <= 30 then "accent" else nil })
end

function popout(ctx) return battery.popout(ctx) end
