local bar = require("../lib/bar")
local preview = require("../lib/preview")
local wifi = require("../lib/wifi")

local function signal(data): number return math.clamp(2 * ((data.rssi or -100) + 100), 0, 100) end

function render(ctx)
    local data, connection = ctx.data.wifi, ctx.data.connection
    local text, color = "\u{F071}", "mutedForeground"
    if connection and connection.kind == "ethernet" then
        text, color = "\u{F0E8}", nil
    elseif data and data.connected then
        text, color = bar.label("\u{F1EB}", signal(data) .. "%"), nil
    end
    return preview.item(ctx, "tr-rede", text, { side = 4, color = color, onClick = preview.full })
end

local function summary(ctx)
    local data, connection, lines = ctx.data.wifi, ctx.data.connection, {}
    if connection and connection.kind == "ethernet" then
        lines[1] = { "Cabo", "conectado", title = true }
    elseif data and data.connected then
        lines[1] = { data.ssid or "Wi-Fi", signal(data) .. "%", title = true }     -- o nome exige a permissao de Localizacao
        if data.band then lines[#lines + 1] = { "Faixa", data.band } end
        if data.security then lines[#lines + 1] = { "Segurança", data.security } end
    else
        return { { "Desconectado" } }
    end
    if ctx.state.ip then lines[#lines + 1] = { "IP", ctx.state.ip } end
    return lines
end

function popout(ctx) return preview.popout(ctx, wifi.popout, summary) end

function trigger(ctx, event)          -- do bin/medir-programas, quando o mouse chega na barra
    if event.name == "ip" then ctx.state.ip = if event.value ~= "" then event.value else nil end
end
