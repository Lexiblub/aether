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

-- The settings app is a normal window: float it, and make it fit small screens
hl.window_rule({
    name = "aether-settings",
    match = { title = "^Aether Settings$" },
    float = true,
    center = true,
    size = "min(1100,monitor_w*0.92) min(720,monitor_h*0.88)",
})
