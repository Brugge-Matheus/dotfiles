local bar = require("../lib/bar")

-- so tem janelas de programas ocultos (o Discord "fechado"): para quem olha, esta vazia
local function looksEmpty(workspace, hidden): boolean
    for _, item in workspace.windows do
        if not hidden[item.bundle] then return false end
    end
    return #workspace.windows > 0
end

function trigger(ctx, event)          -- do launcher/bin/programa
    if event.name ~= "abertos" then return end
    local apps = json.decode(event.value or "")
    if type(apps) == "table" then ctx.state.hidden = apps.hidden end
end

function render(ctx)
    local row = { gap = 4, h = bar.height, bar.space(4),
        onScroll = function(c, event)
            local steps = bar.steps(c, event, "scroll")
            if steps ~= 0 then omniwm.run("switch-workspace " .. (if steps > 0 then "prev" else "next")) end
        end }
    for _, workspace in ctx.data.bar.workspaces do
        if not workspace.focused and looksEmpty(workspace, ctx.state.hidden or {}) then continue end
        local name = workspace.name
        row[#row + 1] = bar.tab({ key = workspace.id, target = "workspace " .. workspace.id, drop = true,
            onClick = "switch-workspace " .. name, help = "Workspace " .. name }, workspace.focused,
            10 + 8 * math.max(2, utf8.len(name) or 1),
            bar.text(name, if workspace.focused then "accent" else "mutedForeground"))
    end
    return ui.row(row)
end
