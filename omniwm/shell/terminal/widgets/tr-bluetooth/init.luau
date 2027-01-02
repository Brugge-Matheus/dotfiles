local bar = require("../lib/bar")
local preview = require("../lib/preview")
local bluetooth = require("../lib/bluetooth")
local look = require("../lib/look")
local menu = require("../lib/menu")
local WAIT = 15                   -- segundos ate desistir de um aparelho que nao responde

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

-- clique num aparelho: conecta ou desconecta. O painel fica aberto e mostra o andamento ate o sistema confirmar.
local function toggle(entry)
    return function(ctx)
        local pending = ctx.state.pending or {}
        local now = pending[entry.id]
        if now and not now.failed and now.target ~= entry.connected then return end       -- ja pedido
        local request = { target = not entry.connected }
        pending[entry.id] = request
        ctx.state.pending = pending
        -- o "bluetooth connect/disconnect" do OmniWM nao faz nada na 0.9.8; o launcher/bin/bluetooth le daqui o que fazer
        local last = tonumber(string.match(omniwm.store.get("bluetooth") or "", " (%d+)$")) or 0
        omniwm.store.set("bluetooth", string.format("%s %s %d", if entry.connected then "disconnect" else "connect", entry.id, last + 1))
        omniwm.invokeFlexCommand("Conectar Bluetooth da barra")
        omniwm.after(WAIT, function()
            local latest = ctx.state.pending or {}
            if latest[entry.id] == request then
                request.failed = true
                ctx.state.pending = latest
            end
        end)
    end
end

local function status(ctx, entry): (string, string)
    local request = (ctx.state.pending or {})[entry.id]
    if request and request.target ~= entry.connected then
        if request.failed then return if request.target then "não respondeu" else "não desconectou", "error" end
        return if request.target then "conectando…" else "desconectando…", "accent"
    end
    return if entry.connected then "conectado" else "desconectado", "secondaryForeground"
end

local function full(ctx)
    local model, width = bluetooth.model(ctx), look.width
    if not model then return look.panel(ctx, { bar.text("Bluetooth indisponível") }) end
    local rows = { w = width + 28, ui.row{ w = width, look.text{ text = "Bluetooth", size = 14, weight = "semibold", grow = 1 },
        look.text{ text = if model.power then "ligado" else "desligado", size = 13, color = "secondaryForeground" } } }
    if #model.devices > 0 then
        local group = { w = width, gap = 2, look.heading("Clique para conectar ou desconectar") }
        -- ordem fixa: o OmniWM poe os conectados primeiro, e um segundo clique no mesmo lugar acertaria outro aparelho
        table.sort(model.devices, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
        for _, entry in model.devices do
            local text, color = status(ctx, entry)
            local row = { key = entry.id, w = width - 24, gap = 8, pad = 4, radius = 2, hover = look.hover, onClick = toggle(entry),
                ui.stack{ w = 32, h = 32, radius = 2, fill = if entry.connected then "accent" else "foreground/0.08",
                    look.glyph{ name = entry.symbol, w = 16, h = 16, color = if entry.connected then "accentForeground" else "secondaryForeground" } },
                ui.column{ gap = 3, center = false, grow = 1,
                    look.text{ text = entry.name, size = 13, maxWidth = 156 },
                    look.text{ text = text, size = 11, color = color, maxWidth = 156 } } }
            if entry.battery then
                row[#row + 1] = look.text{ text = entry.batteryText, size = 11, color = "secondaryForeground", maxWidth = 42 }
                row[#row + 1] = bluetooth.cell(entry.battery)
            end
            group[#group + 1] = ui.row(row)
        end
        rows[#rows + 1] = look.group(group)
    end
    if not model.granted then
        rows[#rows + 1] = look.group{ w = width, hover = look.hover, onClick = menu.choose("tr-bluetooth", "bluetooth authorize"),
            look.text{ text = "Permitir a lista de aparelhos…", size = 13 } }
    end
    rows[#rows + 1] = look.group{ w = width, hover = look.hover, onClick = menu.choose("tr-bluetooth", "bluetooth settings"),
        look.text{ text = "Ajustes de Bluetooth…", size = 13 } }
    return look.panel(ctx, rows)
end

function popout(ctx) return preview.popout(ctx, full, summary) end
