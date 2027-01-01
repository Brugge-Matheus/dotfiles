local bar = require("../lib/bar")

local function scroll(ctx, event)
    local steps = bar.steps(ctx, event, "scroll")
    for _ = 1, math.min(4, math.abs(steps)) do omniwm.run(if steps > 0 then "brightness up" else "brightness down") end
end

function render(ctx)
    local brightness = ctx.data.brightness
    if not brightness or not brightness.available then return bar.empty() end
    return bar.item(bar.label("\u{F185}", math.round(brightness.value) .. "%"), { side = 4, onClick = "brightness settings",
        onScroll = scroll, help = "Brilho (scroll ajusta)" })
end
