-- Precisa da cidade em weather.city no shell/shell.luau; sem ela, nao aparece.
local bar = require("../lib/bar")
local preview = require("../lib/preview")
local weather = require("../lib/weather")

local function icon(code: number): string
    if code >= 95 then return "\u{F0E7}" end                                              -- raio
    if (code >= 71 and code <= 77) or code == 85 or code == 86 then return "\u{F2DC}" end -- floco
    if code >= 51 then return "\u{F043}" end                                              -- gota
    return if code >= 2 then "\u{F0C2}" else "\u{F185}"                                   -- nuvem / sol
end

-- codigos da OMM, os do Open-Meteo
local NAMES = { [0] = "Céu limpo", "Quase limpo", "Parcialmente nublado", "Nublado", [45] = "Neblina", [48] = "Neblina com geada",
    [51] = "Garoa fraca", [53] = "Garoa", [55] = "Garoa forte", [56] = "Garoa congelante", [57] = "Garoa congelante",
    [61] = "Chuva fraca", [63] = "Chuva", [65] = "Chuva forte", [66] = "Chuva congelante", [67] = "Chuva congelante",
    [71] = "Neve fraca", [73] = "Neve", [75] = "Neve forte", [77] = "Neve granulada", [80] = "Pancadas fracas",
    [81] = "Pancadas de chuva", [82] = "Pancadas fortes", [85] = "Pancadas de neve", [86] = "Pancadas de neve",
    [95] = "Trovoada", [96] = "Trovoada com granizo", [99] = "Trovoada com granizo" }

function render(ctx)
    local temp, code = ctx.select("weather", "temp"), ctx.select("weather", "code")
    if not temp or not code then return bar.empty() end
    return preview.item(ctx, "tr-clima", bar.label(icon(code), math.round(temp) .. "°C"), { side = 4, color = "secondaryForeground",
        onClick = preview.full })
end

local function summary(ctx)
    local data = ctx.data.weather
    if not data or not data.temp then return { "Clima indisponível" } end
    local lines = { { NAMES[data.code] or data.condition, math.round(data.temp) .. "°", title = true } }
    local function add(label: string, value: number?, unit: string)
        if value then lines[#lines + 1] = { label, math.round(value) .. unit } end
    end
    add("Mínima", data.low, "°")
    add("Máxima", data.high, "°")
    add("Sensação", data.feels, "°")
    add("Chance de chuva", data.rain, "%")
    add("Umidade", data.humidity, "%")
    return lines
end

function popout(ctx) return preview.popout(ctx, weather.popout, summary) end
