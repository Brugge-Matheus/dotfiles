-- wlr/taskbar: um icone por app aberto, de todas as workspaces. No fim, com um ponto embaixo, os que estao abertos sem
-- janela (o tray do Arch).
local bar = require("../lib/bar")
local look = require("../lib/look")
local menu = require("../lib/menu")

-- janelas que pertencem a um programa auxiliar, sem nome nem icone: mostra o programa de verdade.
-- ownButtons: desenha os proprios botoes, e o "window close" nao funciona
local OWNER = { ["com.valvesoftware.steam.helper"] = { bundle = "com.valvesoftware.steam", name = "Steam", ownButtons = true } }

local function openMenu(item)
    return function(ctx)
        ctx.state.item = item
        omniwm.run("shell toggle tr-apps")
    end
end

-- um clique so chama comandos fixos: o launcher/bin/programa le daqui o que fazer e com qual programa
local function program(action: string, bundle: string)
    return function()
        local last = tonumber(string.match(omniwm.store.get("programa") or "", " (%d+)$")) or 0
        omniwm.store.set("programa", string.format("%s %s %d", action, bundle, last + 1))
        omniwm.invokeFlexCommand("Programa da barra")
    end
end

function render(ctx)
    local row, seen, hidden = { gap = 3, h = bar.height }, {}, ctx.state.hidden or {}
    for _, workspace in ctx.data.bar.workspaces do
        for _, item in workspace.windows do
            if hidden[item.bundle] then continue end          -- oculto conta como sem janela
            local owner = OWNER[item.bundle]
            local target = { id = item.id, window = item.bundle, bundle = if owner then owner.bundle else item.bundle,
                name = if owner then owner.name else item.name, ownButtons = owner ~= nil and owner.ownButtons }
            seen[target.bundle] = true
            row[#row + 1] = bar.tab({ key = item.id, target = "window " .. item.id, preview = true, drag = true,
                onClick = "window focus " .. item.id, onRightClick = openMenu(target), help = target.name }, item.focused, 28,
                if owner then ui.icon{ app = owner.bundle, w = 17, h = 17 }
                else ui.icon{ window = item.id, w = 17, h = 17, placeholder = "app.dashed" })
        end
    end
    for _, pad in ctx.data.bar.scratchpads or {} do
        for _, item in pad.windows or {} do seen[item.bundle] = true end
    end
    for _, app in ctx.state.open or {} do
        local bundle, name = app[1], app[2]
        if not seen[bundle] then
            local tab = bar.tab({ key = bundle, onClick = program("open", bundle), onRightClick = openMenu({ bundle = bundle, name = name }),
                help = name .. " (sem janela)" }, false, 28, ui.icon{ app = bundle, w = 17, h = 17 })
            tab[2] = ui.box{ align = "bottom", w = 3, h = 3, radius = 1.5, fill = "mutedForeground" }
            row[#row + 1] = tab
        end
    end
    return ui.row(row)
end

function trigger(ctx, event)          -- do launcher/bin/programa, quando um programa abre, fecha, se oculta ou volta
    if event.name ~= "abertos" then return end
    local apps = json.decode(event.value or "")
    if type(apps) == "table" then ctx.state.open, ctx.state.hidden = apps.open, apps.hidden end
end

-- Botao direito. Fechar a janela nao basta para quem continua em segundo plano (Discord, Steam...): "Encerrar" fecha o programa.
function popout(ctx)
    local item = ctx.state.item
    if not item then return look.panel(ctx, { bar.text("…") }) end
    local function option(icon: string, text: string, action) return menu.option("tr-apps", 220, icon, text, action) end
    local column = { w = 232, pad = 6, gap = 2 }
    if item.id then
        column[1] = option("\u{F2D0}", "Ir para a janela", "window focus " .. item.id)
        column[2] = option("\u{F00D}", "Fechar a janela", if item.ownButtons then program("close", item.window) else "window close " .. item.id)
    else
        column[1] = option("\u{F2D0}", "Abrir", program("open", item.bundle))
    end
    column[#column + 1] = option("\u{F011}", "Encerrar " .. item.name, program("quit", item.bundle))
    return look.panel(ctx, column)
end
