local bar = require("../lib/bar")
local LOGO, PLAY, PAUSE = "\u{F1BC}", "\u{F04B}", "\u{F04C}"

function render(ctx)
    if ctx.select("media", "bundle") ~= "com.spotify.client" then
        return bar.item(bar.label(LOGO, "Spotify"), { color = "mutedForeground", help = "Abrir o Spotify",
            onClick = function() omniwm.invokeFlexCommand("Abrir Spotify") end })
    end
    local title, artist = ctx.select("media", "title") or "", ctx.select("media", "artist") or ""
    local playing = ctx.select("media", "playing") == true
    local song = if artist ~= "" then title .. " - " .. artist else title
    return bar.item(bar.label(LOGO, bar.label(if playing then PLAY else PAUSE, song)), { maxWidth = 190,
        color = if playing then "success" else "secondaryForeground", help = song,
        onClick = "media open", onRightClick = "media toggle" })
end
