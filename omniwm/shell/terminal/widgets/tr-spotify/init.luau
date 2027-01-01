local bar = require("../lib/bar")
local preview = require("../lib/preview")
local LOGO, PLAY, PAUSE = "\u{F1BC}", "\u{F04B}", "\u{F04C}"

local function open() omniwm.invokeFlexCommand("Abrir Spotify") end

function render(ctx)
    if ctx.select("media", "bundle") ~= "com.spotify.client" then
        return preview.item(ctx, "tr-spotify", bar.label(LOGO, "Spotify"), { color = "mutedForeground",
            onClick = open })
    end
    local title, artist = ctx.select("media", "title") or "", ctx.select("media", "artist") or ""
    local playing = ctx.select("media", "playing") == true
    local song = if artist ~= "" then title .. " - " .. artist else title
    return preview.item(ctx, "tr-spotify", bar.label(LOGO, bar.label(if playing then PLAY else PAUSE, song)), { maxWidth = 190,
        color = if playing then "success" else "secondaryForeground",
        onClick = open, onRightClick = "media toggle" })
end

function popout(ctx)
    local media = ctx.data.media
    if not media or media.bundle ~= "com.spotify.client" then
        return preview.panel(ctx, { { "Spotify", "fechado", title = true }, "clique para abrir" })
    end
    local lines = { { media.title }, media.artist }
    if media.album ~= "" and media.album ~= media.title then lines[#lines + 1] = media.album end
    for _, line in { "", { "Clique", "abre o Spotify" }, { "Botão direito", "toca e pausa" } } do lines[#lines + 1] = line end
    return preview.panel(ctx, lines)
end
