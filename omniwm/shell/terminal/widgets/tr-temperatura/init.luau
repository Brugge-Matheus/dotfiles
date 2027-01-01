-- Temperatura da CPU na barra; ao passar o mouse, CPU, GPU e ventoinhas
local bar = require("../lib/bar")
local preview = require("../lib/preview")
interval = 2
local ICON = "\u{F2C9}"

function render(ctx)
    local _ = ctx.data.sensors          -- pedido ja aqui para o painel abrir completo
    local cpu = ctx.data.thermal and ctx.data.thermal.cpu
    if not cpu then return bar.empty() end
    return preview.system(ctx, "tr-temperatura", bar.label(ICON, math.round(cpu) .. "°"),
        { reserve = bar.label(ICON, "00°"), color = if cpu >= 95 then "error" else nil })
end

function popout(ctx)
    local thermal, sensors = ctx.data.thermal or {}, ctx.data.sensors
    local lines = { { "Temperatura" } }
    if thermal.cpu then lines[#lines + 1] = { "CPU", math.round(thermal.cpu) .. "°" } end
    if thermal.gpu then lines[#lines + 1] = { "GPU", math.round(thermal.gpu) .. "°" } end
    if sensors and #sensors.fans > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = { "Ventoinhas" }
        for index, fan in sensors.fans do
            local rpm = math.round(fan.rpm or 0)
            lines[#lines + 1] = { "Ventoinha " .. index, if rpm > 0 then rpm .. " rpm" else "parada" }
        end
    end
    return preview.panel(ctx, lines)
end
