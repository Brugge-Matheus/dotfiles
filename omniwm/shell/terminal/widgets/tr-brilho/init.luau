local bar = require("../lib/bar")
local preview = require("../lib/preview")
local look = require("../lib/look")
local menu = require("../lib/menu")

local function scroll(ctx, event)
    local steps = bar.steps(ctx, event, "scroll")
    for _ = 1, math.min(4, math.abs(steps)) do omniwm.run(if steps > 0 then "brightness up" else "brightness down") end
end

function render(ctx)
    local brightness = ctx.data.brightness
    if not brightness or not brightness.available then return bar.empty() end
    return preview.item(ctx, "tr-brilho", bar.label("\u{F185}", math.round(brightness.value) .. "%"), { side = 4, onClick = "brightness settings",
        onRightClick = preview.full, onScroll = scroll })
end

-- uma linha por tela; enquanto arrasta, mostra o valor do controle (o do sistema chega um pouco depois)
local function slider(ctx, display, inner: number)
    local id, drag = display.id or "principal", ctx.state.drag
    local level = if drag and drag.id == id then drag.level else display.value / 100
    local command = if display.id then "brightness display " .. display.id .. " set %d" else "brightness set %d"
    return ui.row{ key = id, w = inner, gap = 8,
        look.glyph{ name = "sun.max.fill", w = 18, h = 18 },
        ui.slider{ key = "nivel-" .. id, value = level, w = inner - 76, h = 16, color = "accent",
            onChange = function(c, event)
                if event.value then
                    c.state.drag = { id = id, level = event.value }
                    omniwm.run(string.format(command, math.round(event.value * 100)))
                end
                if event.phase == "ended" or event.phase == "cancelled" then c.state.drag = nil end
            end },
        look.text{ text = math.round(level * 100) .. "%", size = 12, w = 42, reserve = "100%" } }
end

local function full(ctx)
    local brightness, width = ctx.data.brightness, look.width
    local group = { w = width, gap = 8, look.heading("Brilho") }
    local displays = {}
    for _, display in brightness and brightness.displays or {} do
        if display.available then displays[#displays + 1] = display end
    end
    if #displays == 0 and brightness then displays[1] = { value = brightness.value } end
    for _, display in displays do
        if #displays > 1 then group[#group + 1] = look.text{ text = display.name, size = 12, color = "secondaryForeground" } end
        group[#group + 1] = slider(ctx, display, width - 24)
    end
    return look.panel(ctx, { w = width + 28, look.group(group),
        look.group{ w = width, hover = look.hover, onClick = menu.choose("tr-brilho", "brightness settings"),
            look.text{ text = "Ajustes de Telas…", size = 13 } } })
end

local function summary(ctx)
    local brightness = ctx.data.brightness
    return { { "Brilho", math.round(brightness and brightness.value or 0) .. "%", title = true }, "",
        { "Clique", "ajustes de tela" }, { "Botão direito", "abre o controle" }, { "Scroll", "aumenta e diminui" } }
end

function popout(ctx) return preview.popout(ctx, full, summary) end
