-- wlr/taskbar: um icone por app aberto, de todas as workspaces
local bar = require("../lib/bar")

function render(ctx)
    local row = { gap = 3, h = bar.height }
    for _, workspace in ctx.data.bar.workspaces do
        for _, item in workspace.windows do
            row[#row + 1] = bar.tab({ key = item.id, target = "window " .. item.id, menu = true, preview = true, drag = true,
                onClick = "window focus " .. item.id, help = item.name }, item.focused, 28,
                ui.icon{ window = item.id, w = 17, h = 17, placeholder = "app.dashed" })
        end
    end
    return ui.row(row)
end
