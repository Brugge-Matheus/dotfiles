local bar = require("../lib/bar")
local preview = require("../lib/preview")
local audio = require("../lib/audio")
local look = require("../lib/look")

function render(ctx)
    local volume = ctx.data.volume or 0
    local muted = ctx.data.muted or volume == 0
    local icon = if muted or volume < 34 then "\u{F026}" elseif volume < 67 then "\u{F027}" else "\u{F028}"
    return preview.item(ctx, "tr-volume", bar.label(icon, (if muted then 0 else math.round(volume)) .. "%"), { side = 4,
        color = if muted then "mutedForeground" else nil, onClick = "volume mute", onRightClick = preview.full,
        onScroll = function(c, event) audio.scroll(c, event, 5) end })
end

local function full(ctx)
    return look.panel(ctx, { w = look.width + 28, audio.content(ctx, nil, audio.model(ctx)) })
end

local function summary(ctx)
    local lines = { { "Volume", if ctx.data.muted then "mudo" else math.round(ctx.data.volume or 0) .. "%", title = true } }
    for _, output in ctx.data.outputs or {} do
        if output.default then lines[#lines + 1] = output.name end
    end
    for _, line in { "", { "Clique", "liga e desliga o som" }, { "Botão direito", "saídas e apps" },
        { "Scroll", "aumenta e diminui" } } do lines[#lines + 1] = line end
    return lines
end

function popout(ctx) return preview.popout(ctx, full, summary) end
