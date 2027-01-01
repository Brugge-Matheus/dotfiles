local bar = require("../lib/bar")
local preview = require("../lib/preview")

local function scroll(ctx, event)
    local steps = bar.steps(ctx, event, "scroll")
    for _ = 1, math.min(4, math.abs(steps)) do omniwm.run(if steps > 0 then "brightness up" else "brightness down") end
end

function render(ctx)
    local brightness = ctx.data.brightness
    if not brightness or not brightness.available then return bar.empty() end
    return preview.item(ctx, "tr-brilho", bar.label("\u{F185}", math.round(brightness.value) .. "%"), { side = 4, onClick = "brightness settings",
        onScroll = scroll })
end

function popout(ctx)
    local brightness = ctx.data.brightness
    return preview.panel(ctx, { { "Brilho", math.round(brightness and brightness.value or 0) .. "%", title = true }, "",
        { "Clique", "ajustes de tela" }, { "Scroll", "aumenta e diminui" } })
end
