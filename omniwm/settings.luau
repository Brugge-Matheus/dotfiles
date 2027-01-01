--!strict
-- OmniWM (so no macOS): layout e aparencia. Equivale ao hypr/hyprland.lua do Arch.
-- Atalhos, PiP e regras de janela ficam no init.luau. A janela de Settings do app tambem grava neste arquivo.
local settings: OmniWMSettings = {
    general = {
        defaultLayoutType = "dwindle",
        animationsEnabled = true,
        slideWorkspaceSwitches = true,        -- desliza ao trocar de workspace (pede a permissao Gravacao de Tela)
        workspaceSlideDirection = "horizontal",
        ipcEnabled = true,                    -- omniwmctl (o "hyprctl" daqui)
    },

    focus = {
        followsMouse = true,                  -- follow_mouse = 1
        moveMouseToFocusedWindow = false,     -- no_warps
        followsWindowToMonitor = true,        -- SUPER+SHIFT+numero: vai junto com a janela
    },

    -- gaps_in = 3 (3 + 3 entre duas janelas) e gaps_out = 8
    gaps = {
        size = 6,
        outer = { left = 8, right = 8, top = 41, bottom = 8 },  -- top conta da borda fisica: barra de menus (33) + 8
    },

    dwindle = {
        smartSplit = false,
        singleWindowFit = "9999x9999",        -- janela sozinha tambem respeita os gaps ("fill" os ignoraria)
    },

    borders = {
        enabled = true,
        width = 1,
        color = { red = 0.8392, green = 0.6588, blue = 0.2902, alpha = 1.0 },      -- #d6a84a
        inactiveWindowDimming = { enabled = true, direction = "dark", strength = 0.12 },
    },

    gestures = {
        mouseMoveModifier = "option",         -- SUPER + botao esquerdo: move
        mouseResizeModifier = "option",       -- SUPER + botao direito: redimensiona
        scrollEnabled = false,                -- so serve ao Niri e disputaria os 3 dedos
        workspaceSwipeEnabled = true,
        workspaceSwipeFingerCount = 3,
        workspaceSwipeAxis = "horizontal",
    },

    -- barra: o visual e os modulos ficam em shell/terminal (tema da Waybar)
    workspaceBar = {
        enabled = true,
        hoverPreviewsEnabled = true,          -- passar o mouse num app da barra mostra a janela
        hideEmptyWorkspaces = true,           -- so mostra as workspaces em uso (e a atual)
    },
    hiddenBar = { enabled = false },          -- exigiria Acesso Total ao Disco
    clipboard = { historyEnabled = true },       -- aba Copiados do launcher; ignora o que os gerenciadores de senha marcam como secreto

    quakeTerminal = {
        enabled = true,
        position = "center",
        widthPercent = 64.0,
        heightPercent = 56.0,
        animationDuration = 0.08,
        autoHide = true,            -- some ao focar outra janela, como o rofi
        monitorMode = "focusedWindow",
        provider = "ghostty",
    },

    -- vazio de proposito: desliga os atalhos de fabrica; os nossos estao no init.luau
    hotkeys = {},

    workspaces = {
        { id = "2C3174C1-3A10-4400-825F-D12CE82DDB6A", name = "1", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "7511B0E0-2CFB-4F37-81EC-D67F6C91BBF1", name = "2", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "525EBBD7-5DA5-46BB-AF7E-E83471640F9E", name = "3", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "B8F0A127-4276-42A1-9A47-81E464BDE3B2", name = "4", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "606C6792-D89F-4AE2-8E39-FC9AC72D6871", name = "5", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "4B54B664-8F23-4785-8D7E-C90721798FAC", name = "6", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "9859F578-03DC-4CF4-8617-3F1834E6E539", name = "7", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "3A272640-EA9A-4EDA-AEC5-E0932D151E83", name = "8", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "D10FDC7B-DBC2-4B03-87F6-C5094A649327", name = "9", layoutType = "dwindle", monitorAssignment = { type = "main" } },
        { id = "3531E888-CF39-41D1-979D-90716AC73730", name = "10", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    },
}
return settings
