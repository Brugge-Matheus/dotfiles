-- CPU: uso na barra; ao passar o mouse, cada nucleo e os programas que mais pesam
local bar = require("../lib/bar")
local preview = require("../lib/preview")
interval = 2
local ICON = "\u{F2DB}"

function render(ctx)
    local _ = ctx.data.cpuDetail          -- pedido ja aqui para o painel abrir completo
    local use = ctx.data.cpu
    if not use then return bar.empty() end
    return preview.system(ctx, "tr-cpu", bar.label(ICON, math.round(use) .. "%"), { reserve = bar.label(ICON, "00%"),
        color = if use >= 85 then "accent" else nil })
end

function popout(ctx)
    local detail = ctx.data.cpuDetail
    local lines = { { "CPU", math.round(ctx.data.cpu or 0) .. "%", title = true } }
    if detail then
        lines[#lines + 1] = ""
        lines[#lines + 1] = { "Núcleos" }
        local half = math.ceil(#detail.cores / 2)
        for row = 1, half do
            local cells = {}
            for index = row, #detail.cores, half do
                cells[#cells + 1] = string.format("%2d %3d%%", index - 1, math.round(detail.cores[index]))
            end
            lines[#lines + 1] = table.concat(cells, "      ")
        end
    end
    return preview.panel(ctx, preview.programs(ctx, lines))
end

function trigger(ctx, event) preview.trigger(ctx, event) end
