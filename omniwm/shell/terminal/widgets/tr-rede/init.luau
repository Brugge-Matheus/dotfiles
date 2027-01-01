local bar = require("../lib/bar")
local wifi = require("../lib/wifi")

function render(ctx)
    local data, connection = ctx.data.wifi, ctx.data.connection
    local text, color, help = "\u{F071}", "mutedForeground", "Desconectado"
    if connection and connection.kind == "ethernet" then
        text, color, help = "\u{F0E8}", nil, "Cabo"
    elseif data and data.connected then
        local signal = math.clamp(2 * ((data.rssi or -100) + 100), 0, 100)
        text, color, help = bar.label("\u{F1EB}", signal .. "%"), nil, data.ssid or "Wi-Fi"
    end
    return bar.item(text, { side = 4, color = color, help = help, onClick = ui.popout })
end

function popout(ctx) return wifi.popout(ctx) end
