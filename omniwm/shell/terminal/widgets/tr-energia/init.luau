local bar = require("../lib/bar")
local look = require("../lib/look")
local ACTIONS = {
    { "\u{F023}", "Bloquear", "session lock" },
    { "\u{F08B}", "Sair", "session logout" },
    { "\u{F186}", "Suspender", function() omniwm.invokeFlexCommand("Suspender") end },
    { "\u{F021}", "Reiniciar", "session restart" },
    { "\u{F011}", "Desligar", "session shutdown" },
}

function render(_)
    return bar.item("\u{F011}", { color = "error", side = 10, onClick = ui.popout, help = "Energia" })
end

function popout(ctx)
    local rows = { w = 172, pad = 6, gap = 2 }
    for _, action in ACTIONS do
        rows[#rows + 1] = ui.row{ key = action[2], w = 160, h = 28, radius = 2, hover = "highestSurface", onClick = action[3],
            bar.space(8), bar.text(bar.icon(action[1]), "accent"), bar.space(4), bar.text(action[2]) }
    end
    return look.panel(ctx, rows)
end
