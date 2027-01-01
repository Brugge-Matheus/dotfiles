-- Painel que abre ao passar o mouse num modulo e fecha ao sair, como o tooltip da Waybar.
local bar = require("./bar")
local look = require("./look")
local preview = { delay = 0.25 }
local COLUMNS = 34                                     -- largura do painel, em letras

-- id: nome do widget
function preview.item(ctx, id: string, text: string, opts)
    local state = ctx.state
    opts.side = 6
    state.leave = state.leave or 0
    local function leave()
        state.over = false
        -- So o painel sabe se ainda esta aberto (um clique fora tambem o fecha). Se estiver, ele se redesenha na hora e
        -- iguala seen a leave; so entao e seguro alternar, senao o "toggle" abriria de novo.
        state.leave += 1
        omniwm.after(0.05, function()
            if state.seen == state.leave then omniwm.run("shell toggle " .. id) end
        end)
    end
    opts.onClick = function() leave(); omniwm.invokeFlexCommand("Monitor do sistema") end
    local item = bar.item(text, opts)
    item.hoverDelay = preview.delay
    item.onHover = function(_, event)
        if event.phase == "began" then
            state.over, state.seen = true, state.leave
            omniwm.run("shell toggle " .. id)
        elseif event.phase == "ended" then
            leave()
        end
    end
    return item
end

-- lines: { {"titulo"}, {"rotulo", "valor"}, "texto", "" }
function preview.panel(ctx, lines)
    local state = ctx.state
    state.seen = state.leave
    local width = ctx.format.measure(string.rep("0", COLUMNS), { font = bar.font, size = bar.size, weight = "medium" })
    local column = { w = width + 28, gap = 4 }
    for index, line in lines do
        local key = tostring(index)
        if line == "" then
            column[#column + 1] = ui.box{ key = key, w = width, h = 6 }
        elseif type(line) == "string" then
            column[#column + 1] = bar.text(line, "secondaryForeground", { key = key, weight = "medium" })
        else
            local title = #line == 1 or line.title
            column[#column + 1] = ui.row{ key = key, w = width,
                bar.text(line[1], if title then "accent" else "secondaryForeground",
                    { weight = if title then "semibold" else "medium", grow = 1, maxWidth = width * 0.72 }),
                if line[2] then bar.text(line[2], line.color, { weight = "medium" }) else nil }
        end
    end
    return look.panel(ctx, column)
end

-- programas que mais usam (o bin/medir-programas envia enquanto o mouse esta na barra)
function preview.programs(ctx, lines)
    lines[#lines + 1] = ""
    lines[#lines + 1] = { "Quem está usando" }
    local top = ctx.state.top
    if not top then
        lines[#lines + 1] = "medindo…"
    elseif #top == 0 then
        lines[#lines + 1] = "ninguém no momento"
    else
        for _, app in top do lines[#lines + 1] = { app[1], string.format("%.1f%%", app[2]) } end
    end
    return lines
end

function preview.trigger(ctx, event)
    if event.name ~= "programas" then return end
    local top = json.decode(event.value or "")
    if type(top) == "table" then ctx.state.top = top end
end

function preview.size(bytes: number): string
    return if bytes >= 2^30 then string.format("%.1fG", bytes / 2^30) else string.format("%.0fM", bytes / 2^20)
end

return table.freeze(preview)
