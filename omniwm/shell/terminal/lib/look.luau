-- Paineis que abrem ao clicar (volume, wifi, calendario...): cantos de 2px, fundo solido e a mesma fonte.
return require("./skin")({
    hover = "highestSurface",
    radius = function(_) return 2 end,
    text = function(props)
        if props.color == nil and props.role == "secondary" then props.color = "secondaryForeground" end
        props.role = nil
        props.font = props.font or "JetBrainsMono Nerd Font"
        return ui.text(props)
    end,
    panel = function(_, props)
        props.pad = props.pad or 14
        props.gap = props.gap or 12
        props.radius = 2
        props.material = "clear"
        props.fill = "background"
        props.border = "#30303A"
        props.borderWidth = 1
        props.center = false
        return ui.column(props)
    end,
})
