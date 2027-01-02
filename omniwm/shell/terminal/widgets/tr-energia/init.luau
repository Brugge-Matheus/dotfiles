local bar = require("../lib/bar")
local look = require("../lib/look")
local menu = require("../lib/menu")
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
        rows[#rows + 1] = menu.option("tr-energia", 160, action[1], action[2], action[3])
    end
    return look.panel(ctx, rows)
end
