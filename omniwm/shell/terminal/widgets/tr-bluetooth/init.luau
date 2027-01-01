local bar = require("../lib/bar")
local preview = require("../lib/preview")
local bluetooth = require("../lib/bluetooth")

function render(ctx)
    local data, connected = ctx.data.bluetooth, 0
    for _, device in data and data.devices or {} do
        if device.connected then connected += 1 end
    end
    return preview.item(ctx, "tr-bluetooth", if connected > 0 then bar.label("\u{F293}", tostring(connected)) else "\u{F293}", { side = 4,
        color = if data and data.power then nil else "mutedForeground", onClick = preview.full })
end

local function summary(ctx)
    local data = ctx.data.bluetooth
    local lines = { { "Bluetooth", if data and data.power then "ligado" else "desligado", title = true } }
    if not data or not data.power then return lines end
    for _, device in data.devices do
        if device.connected then
            local level = device.battery or device.left or device.right
            lines[#lines + 1] = { device.name, if level then math.round(level) .. "%" else "conectado" }
        end
    end
    if #lines == 1 then lines[2] = "nenhum aparelho conectado" end
    return lines
end

function popout(ctx) return preview.popout(ctx, bluetooth.popout, summary) end
