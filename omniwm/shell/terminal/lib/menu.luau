-- Menus da barra: escolher uma opcao executa e fecha o painel. Use em toda lista de acoes; controles que se ajustam varias
-- vezes (volume, brilho, redes...) continuam abertos.
local bar = require("./bar")
local menu = {}

-- id: nome do widget dono do painel; action: comando do OmniWM ou funcao. Devolve o onClick.
function menu.choose(id: string, action)
    return function(ctx, event)
        if type(action) == "string" then omniwm.run(action) else action(ctx, event) end
        omniwm.run("shell toggle " .. id)          -- o clique veio de dentro dele, entao esta aberto: isto fecha
    end
end

function menu.option(id: string, width: number, icon: string, text: string, action)
    return ui.row{ key = text, w = width, h = 28, radius = 2, hover = "highestSurface", onClick = menu.choose(id, action),
        bar.space(8), bar.text(bar.icon(icon), "accent"), bar.space(4), bar.text(text, nil, { maxWidth = width - 40 }) }
end

return table.freeze(menu)
