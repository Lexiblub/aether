-- Aether: how Hyprland draws the shell.

-- Blur what is behind the panels, but not behind their rounded corners
hl.layer_rule({
    name = "aether-glass",
    match = { namespace = "^aether-.+$" },
    blur = true,
    ignore_alpha = 0.3,
})
hl.layer_rule({
    name = "aether-no-glass",
    match = { namespace = "^aether-(wallpaper|desktop|edge|corners|region|pin|draw)$" },
    blur = false,
})

-- What lies over the whole screen is there at once
hl.layer_rule({
    name = "aether-still",
    match = { namespace = "^aether-(region|draw|edge|corners)$" },
    no_anim = true,
})

-- Panels slide in from the edge they are attached to
hl.layer_rule({
    name = "aether-slide",
    match = { namespace = "^aether-(controlcenter|assistant)$" },
    animation = "slide right",
})
hl.layer_rule({
    name = "aether-popin",
    match = { namespace = "^aether-launcher$" },
    animation = "popin 90%",
})

-- A window that is alone gets the whole screen, if you switched that on (Settings, Windows)
if require("aether-tools").setting("smartGaps") == "true" then
    for i, place in ipairs({ "w[tv1]s[false]", "f[1]s[false]" }) do
        hl.workspace_rule({ workspace = place, gaps_out = 0, gaps_in = 0 })
        hl.window_rule({ name = "aether-alone-" .. i, match = { float = false, workspace = place }, border_size = 0, rounding = 0 })
    end
end

-- The settings app is a normal window: float it, and make it fit small screens
hl.window_rule({
    name = "aether-settings",
    match = { title = "^Aether Settings$" },
    float = true,
    center = true,
    size = "min(1100,monitor_w*0.92) min(720,monitor_h*0.88)",
})

hl.window_rule({
    name = "aether-welcome",
    match = { title = "^Welcome to Aether$" },
    float = true,
    center = true,
    size = "min(860,monitor_w*0.92) min(640,monitor_h*0.88)",
})

hl.window_rule({
    name = "aether-files",
    match = { title = "^Aether Files$" },
    float = true,
    center = true,
    size = "min(900,monitor_w*0.92) min(600,monitor_h*0.88)",
})

hl.window_rule({
    name = "aether-editor",
    match = { title = "^Edit picture$" },
    float = true,
    center = true,
})

-- Pinned pictures and the camera mirror stay on top, on every workspace
hl.window_rule({
    name = "aether-pins",
    match = { title = "^(Pinned picture [0-9]+|Camera mirror)$" },
    float = true,
    pin = true,
    no_initial_focus = true,
    keep_aspect_ratio = true,
})
