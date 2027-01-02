-- wlr/taskbar: um icone por app aberto, de todas as workspaces
local bar = require("../lib/bar")
local look = require("../lib/look")
local menu = require("../lib/menu")

local function openMenu(item)
    return function(ctx)
        ctx.state.item = { id = item.id, bundle = item.bundle, name = item.name }
        omniwm.run("shell toggle tr-apps")
    end
end

function render(ctx)
    local row = { gap = 3, h = bar.height }
    for _, workspace in ctx.data.bar.workspaces do
        for _, item in workspace.windows do
            row[#row + 1] = bar.tab({ key = item.id, target = "window " .. item.id, preview = true, drag = true,
                onClick = "window focus " .. item.id, onRightClick = openMenu(item), help = item.name }, item.focused, 28,
                ui.icon{ window = item.id, w = 17, h = 17, placeholder = "app.dashed" })
        end
    end
    return ui.row(row)
end

-- Botao direito. Fechar a janela nao basta para quem continua em segundo plano (Discord, Spotify...): "Encerrar" fecha o programa.
function popout(ctx)
    local item = ctx.state.item
    if not item then return look.panel(ctx, { bar.text("…") }) end
    local function option(icon: string, text: string, action) return menu.option("tr-apps", 220, icon, text, action) end
    return look.panel(ctx, { w = 232, pad = 6, gap = 2,
        option("\u{F2D0}", "Ir para a janela", "window focus " .. item.id),
        option("\u{F00D}", "Fechar a janela", "window close " .. item.id),
        option("\u{F011}", "Encerrar " .. item.name, function()
            local last = tonumber(string.match(omniwm.store.get("encerrar") or "", " (%d+)$")) or 0
            omniwm.store.set("encerrar", item.bundle .. " " .. last + 1)   -- o launcher/bin/encerrar le daqui qual programa
            omniwm.invokeFlexCommand("Encerrar programa da barra")
        end) })
end
