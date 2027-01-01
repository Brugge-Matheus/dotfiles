-- GPU: uso na barra; ao passar o mouse, temperatura e os programas que mais pesam
local bar = require("../lib/bar")
local preview = require("../lib/preview")
interval = 2
local ICON = "\u{F08AE}"

function render(ctx)
    local use = ctx.data.gpu
    if not use then return bar.empty() end
    return preview.system(ctx, "tr-gpu", bar.label(ICON, math.round(use) .. "%"), { reserve = bar.label(ICON, "00%"),
        color = if use >= 85 then "accent" else nil })
end

function popout(ctx)
    local thermal = ctx.data.thermal
    local lines = { { thermal and thermal.gpuName or "GPU", math.round(ctx.data.gpu or 0) .. "%", title = true } }
    if thermal and thermal.gpu then lines[#lines + 1] = { "Temperatura", math.round(thermal.gpu) .. "°" } end
    return preview.panel(ctx, preview.programs(ctx, lines))
end

function trigger(ctx, event) preview.trigger(ctx, event) end
