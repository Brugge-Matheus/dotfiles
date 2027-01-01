local bar = require("../lib/bar")
local audio = require("../lib/audio")
local look = require("../lib/look")

function render(ctx)
    local volume = ctx.data.volume or 0
    local muted = ctx.data.muted or volume == 0
    local icon = if muted or volume < 34 then "\u{F026}" elseif volume < 67 then "\u{F027}" else "\u{F028}"
    return bar.item(bar.label(icon, (if muted then 0 else math.round(volume)) .. "%"), { side = 4,
        color = if muted then "mutedForeground" else nil, onClick = "volume mute", onRightClick = ui.popout,
        onScroll = function(c, event) audio.scroll(c, event, 5) end,
        help = "Volume: clique muta, botão direito abre o painel, scroll ajusta" })
end

function popout(ctx)
    return look.panel(ctx, { w = look.width + 28, audio.content(ctx, nil, audio.model(ctx)) })
end
