-- Memoria: uso na barra; ao passar o mouse, memoria, swap e disco
local bar = require("../lib/bar")
local preview = require("../lib/preview")
interval = 2
local ICON = "\u{F0E4}"
local PRESSURE = { normal = "normal", warning = "alta", critical = "crítica" }
local COLOR = { warning = "accent", critical = "error" }

function render(ctx)
    local _ = ctx.data.memoryDetail          -- pedido ja aqui para o painel abrir completo
    local use, system = ctx.data.memory, ctx.data.system
    if not use then return bar.empty() end
    return preview.system(ctx, "tr-memoria", bar.label(ICON, math.round(use) .. "%"),
        { reserve = bar.label(ICON, "00%"), color = system and COLOR[system.memory.pressure or ""] })
end

function popout(ctx)
    local size, memory, system = preview.size, ctx.data.memoryDetail, ctx.data.system
    local lines = { { "Memória", math.round(ctx.data.memory or 0) .. "%", title = true } }
    local function add(...) for _, line in { ... } do lines[#lines + 1] = line end end
    if memory then
        local used = memory.total * memory.usedPercent / 100
        add({ "Usada", size(used) .. " de " .. size(memory.total) }, { "Disponível", size(memory.total - used) },
            { "Aplicativos", size(memory.app) }, { "Sistema (fixa)", size(memory.wired) },
            { "Comprimida", size(memory.compressed) }, { "Cache (liberável)", size(memory.cache) })
    end
    local pressure = system and system.memory.pressure
    if pressure then add({ "Pressão", PRESSURE[pressure], color = COLOR[pressure] }) end
    if memory and memory.swap then
        add("", { "Swap" }, { "Ocupada", if memory.swap.total == 0 then "sem uso"
            else size(memory.swap.used) .. " de " .. size(memory.swap.total) })
    end
    if system then
        local disk = system.disk
        add("", { "Disco", math.round(100 * disk.used / disk.total) .. "%", title = true },
            { "Ocupado", size(disk.used) .. " de " .. size(disk.total) }, { "Livre", size(disk.total - disk.used) })
    end
    return preview.panel(ctx, lines)
end
