-- Pecas da barra: um modulo = texto unico (icone Nerd Font + valor), como na Waybar.
local bar = { font = "JetBrainsMono Nerd Font", size = 13, height = 28 }

function bar.text(text: string, color: string?, extra)
    local props = { text = text, font = bar.font, size = bar.size, weight = "semibold", color = color or "foreground" }
    for key, value in extra or {} do props[key] = value end
    return ui.text(props)
end

-- Glifos largos passam da celula da fonte: esses levam dois espacos antes do valor.
local NARROW = { ["\u{F2C9}"] = true, ["\u{F026}"] = true, ["\u{F0E7}"] = true, ["\u{F043}"] = true }
function bar.label(icon: string, value: string): string
    return icon .. (if NARROW[icon] then " " else "  ") .. value
end

-- Icone sozinho: sem nada depois, o que passa da celula seria cortado. O espaco fixo (nbsp) da a largura que falta.
function bar.icon(icon: string): string
    return icon .. "\u{A0}"
end

function bar.space(width: number)
    return ui.box{ w = width, h = 1 }
end

-- opts: color, side (respiro lateral), reserve, weight, maxWidth, onClick, onRightClick, onScroll, help, key
function bar.item(text: string, opts)
    local side = opts.side or 7
    local alone = utf8.len(text) == 1
    return ui.row{ key = opts.key, h = bar.height, radius = 2, hover = if opts.onClick then "elevatedSurface" else nil,
        onClick = opts.onClick, onRightClick = opts.onRightClick, onScroll = opts.onScroll, help = opts.help,
        bar.space(side),
        bar.text(if alone then bar.icon(text) else text, opts.color, { reserve = opts.reserve, weight = opts.weight, maxWidth = opts.maxWidth }),
        bar.space(if alone then math.max(side - 3, 0) else side) }
end

-- botao com sublinhado ambar quando ativo (workspaces e apps)
function bar.tab(props, active: boolean, width: number, child)
    props.w, props.h, props.radius, props.hover = width, 24, 2, "highestSurface"
    props[1] = child
    if active then props[2] = ui.box{ align = "bottom", w = width, h = 1, fill = "accent" } end
    return ui.stack(props)
end

-- acumula o scroll do trackpad e devolve passos inteiros
function bar.steps(ctx, event, name: string): number
    local total = (ctx.state[name] or 0) + (if event.precise then event.dy / 14 else event.dy)
    local whole = if total >= 0 then math.floor(total) else math.ceil(total)
    ctx.state[name] = total - whole
    return whole
end

bar.empty = function() return ui.box{ w = 0, h = 0 } end
return table.freeze(bar)
