-- Aether: what you changed about Hyprland in the settings app.
--
-- The app keeps it in ~/.config/aether/hyprland.json and writes it out as
-- hyprland.lua next to it. That file is read after all of your own config, so a
-- change in the app always does something. "Reset" in the app takes it out again,
-- and what your own config says counts once more.

local path = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/aether/hyprland.lua"

hl.on("config.reloaded", function()
    -- Not with require: then Hyprland would read everything again each time the app saves
    local file = io.open(path)
    if not file then return end
    local source = file:read("a")
    file:close()
    local run = load(source, "=" .. path)
    if run then run() end
end)
