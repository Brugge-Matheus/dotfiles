-- Precisa da cidade em weather.city no shell/shell.luau; sem ela, nao aparece.
local bar = require("../lib/bar")
local weather = require("../lib/weather")

local function icon(code: number): string
    if code >= 95 then return "\u{F0E7}" end                                              -- raio
    if (code >= 71 and code <= 77) or code == 85 or code == 86 then return "\u{F2DC}" end -- floco
    if code >= 51 then return "\u{F043}" end                                              -- gota
    return if code >= 2 then "\u{F0C2}" else "\u{F185}"                                   -- nuvem / sol
end

function render(ctx)
    local temp, code = ctx.select("weather", "temp"), ctx.select("weather", "code")
    if not temp or not code then return bar.empty() end
    return bar.item(bar.label(icon(code), math.round(temp) .. "°C"), { side = 4, color = "secondaryForeground",
        onClick = ui.popout, help = ctx.select("weather", "condition") })
end

function popout(ctx) return weather.popout(ctx) end
