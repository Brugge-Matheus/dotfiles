local bar = require("../lib/bar")
local bluetooth = require("../lib/bluetooth")

function render(ctx)
    local data, connected = ctx.data.bluetooth, 0
    for _, device in data and data.devices or {} do
        if device.connected then connected += 1 end
    end
    return bar.item(if connected > 0 then bar.label("\u{F293}", tostring(connected)) else "\u{F293}", { side = 4, help = "Bluetooth",
        color = if data and data.power then nil else "mutedForeground", onClick = ui.popout })
end

function popout(ctx) return bluetooth.popout(ctx) end
