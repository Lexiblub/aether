-- Hyprland config, written by Aether's installer because you had none.
-- It is yours now: change anything you like.
--
-- Every option:  https://wiki.hypr.land/configuring/
-- Aether's keys: run 'aether keys'

local terminal = "kitty"

---------------------------------------------------------------- screen --------

hl.monitor({
    output = "",            -- every screen that has no rule of its own
    mode = "preferred",
    position = "auto",
    scale = "auto",         -- or a number, such as 1.25
})

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

----------------------------------------- keyboard, touchpad, touchscreen ------

hl.config({
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
        },
    },
    gestures = {
        workspace_swipe_touch = true,   -- swipe from the edge of a touchscreen
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

----------------------------------------------------------------- looks --------

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 12,
        border_size = 2,
        col = {
            active_border = { colors = { "rgba(cba6f7ff)", "rgba(89b4faff)" }, angle = 45 },
            inactive_border = "rgba(45475aaa)",
        },
        layout = "dwindle",
        resize_on_border = true,
    },
    decoration = {
        rounding = 12,
        blur = { enabled = true, size = 6, passes = 2 },
        shadow = { enabled = true, range = 18, render_power = 2, color = "rgba(00000044)" },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
    },
})

hl.curve("ease", { type = "bezier", points = { { 0.25, 0.1 }, { 0.25, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "ease" })

------------------------------------------------------------------ keys --------
-- None of these clash with Aether's keys.

hl.bind("SUPER + Q", hl.dsp.exec_cmd(terminal), { description = "Terminal" })
hl.bind("SUPER + W", hl.dsp.window.close(), { description = "Close the window" })
hl.bind("SUPER + F", hl.dsp.window.fullscreen(), { description = "Full screen" })
hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }), { description = "Let the window float, or put it back" })
hl.bind("SUPER + J", hl.dsp.layout("togglesplit"), { description = "Side by side, or on top of each other" })
hl.bind("SUPER + SHIFT + M", hl.dsp.exit(), { description = "Log out" })

-- Move the focus with the arrow keys
for _, direction in ipairs({ "left", "right", "up", "down" }) do
    hl.bind("SUPER + " .. direction, hl.dsp.focus({ direction = direction }), { description = "Go to the window next to this one" })
end

-- Super + 1..0 goes to a workspace, with Shift it takes the window along
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }), { description = "Go to this workspace" })
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Take the window to this workspace" })
end

-- Drag windows with Super + left button, resize them with Super + right button
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move the window" })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize the window" })
