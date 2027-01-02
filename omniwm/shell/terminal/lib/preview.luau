-- Painel que abre ao passar o mouse num modulo e fecha ao sair, como o tooltip da Waybar.
-- Quem tem painel completo (redes, aparelhos...) usa preview.full no clique: o resumo da lugar a ele.
local bar = require("./bar")
local look = require("./look")
local preview = { delay = 0.25 }
local COLUMNS = 34                                     -- largura do painel, em letras

-- So o painel sabe se esta aberto (um clique fora tambem o fecha). Se estiver, ele se redesenha na hora em que ping muda e
-- iguala pong a ele; sem essa pergunta, um "shell toggle" fora de hora abriria em vez de fechar.
local function ask(state, answer: (boolean) -> ())
    state.ping = (state.ping or 0) + 1
    omniwm.after(0.05, function() answer(state.pong == state.ping) end)
end

local function toggle(state) omniwm.run("shell toggle " .. state.id) end

-- fecha o resumo (o painel completo fica ate um clique fora)
function preview.close(ctx)
    local state = ctx.state
    ask(state, function(open) if open and not state.full then toggle(state) end end)
end

-- onClick/onRightClick: abre ou fecha o painel completo
function preview.full(ctx)
    local state = ctx.state
    ask(state, function(open)
        if open and not state.full then
            state.full = true
        else
            state.full = not open
            toggle(state)
        end
    end)
end

-- abrir e fechar por atalho (fora do mouse), seja qual for o estado atual
function preview.show(ctx)
    local state = ctx.state
    ask(state, function(open) state.full = true; if not open then toggle(state) end end)
end
function preview.check(ctx, answer: (boolean) -> ()) ask(ctx.state, answer) end
function preview.hide(ctx)
    local state = ctx.state
    ask(state, function(open) state.full = false; if open then toggle(state) end end)
end

-- id: nome do widget; item: o que o render devolve
function preview.attach(ctx, id: string, item)
    local state = ctx.state
    state.id = id
    item.help = nil
    item.hoverDelay = preview.delay
    item.onHover = function(c, event)
        if event.phase == "began" then
            state.over = true
            ask(state, function(open)
                if open or not state.over then return end
                state.full = false
                toggle(state)
            end)
        elseif event.phase == "ended" then
            state.over = false
            preview.close(c)
        end
    end
    return item
end

function preview.item(ctx, id: string, text: string, opts)
    return preview.attach(ctx, id, bar.item(text, opts))
end

-- modulos do sistema: o clique abre o btop
function preview.system(ctx, id: string, text: string, opts)
    opts.side = 6
    opts.onClick = function(c) preview.close(c); omniwm.invokeFlexCommand("Monitor do sistema") end
    return preview.item(ctx, id, text, opts)
end

-- lines: { {"titulo"}, {"rotulo", "valor"}, "texto", "" }
function preview.panel(ctx, lines)
    ctx.state.pong = ctx.state.ping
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

-- popout do widget: o painel completo, se foi pedido no clique, ou o resumo
function preview.popout(ctx, full: (any) -> any, lines: (any) -> any)
    ctx.state.pong = ctx.state.ping
    return if ctx.state.full then full(ctx) else preview.panel(ctx, lines(ctx))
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
