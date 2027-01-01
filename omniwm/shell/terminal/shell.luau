-- Barra com a ordem dos modulos da waybar/config.jsonc. O notch divide a tela: "center" encosta nele pela esquerda.
return {
    theme = "terminal",
    leading = { "tr-workspaces", "tr-spotify", "tr-apps" },
    center = { "tr-cpu", "tr-memoria", "tr-temperatura", "tr-gpu" },
    trailing = { "tr-clima", "tr-brilho", "tr-volume", "tr-bluetooth", "tr-rede", "tr-bateria", "tr-relogio", "tr-energia" },
    -- quem fica quando falta espaco (do mais para o menos importante)
    priority = { "tr-workspaces", "tr-relogio", "tr-bateria", "tr-volume", "tr-rede", "tr-energia",
        "tr-cpu", "tr-memoria", "tr-temperatura", "tr-gpu", "tr-apps", "tr-brilho", "tr-bluetooth", "tr-clima", "tr-spotify" },
    workspaceBar = {
        position = "overlappingMenuBar",
        fullWidth = true,
        fullWidthNotchMode = "leftOfNotch",
        height = 32,
        reserveLayoutSpace = true,
        barFill = "background",
        backgroundOpacity = 1,
        barBorder = "border",
        transparentBackground = false,
        solidBlackBackground = false,
        showItemBackgrounds = false,
        showAccentHighlights = true,
        systemStatsButton = false,
    },
}
