local bar = require("../lib/bar")
local calendar = require("../lib/calendar")
local DAYS = { "Domingo", "Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado" }
local MONTHS = { "janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro" }

function render(ctx)
    local _ = ctx.data.clock   -- redesenha a cada minuto
    local now = os.date("*t")
    return bar.item(string.format("\u{F017}  %s, %02d de %s  %02d:%02d", DAYS[now.wday], now.day, MONTHS[now.month], now.hour, now.min),
        { weight = "bold", onClick = ui.popout, help = "Calendário" })
end

function popout(ctx) return calendar.popout(ctx) end
