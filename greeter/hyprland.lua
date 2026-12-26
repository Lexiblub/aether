-- The Hyprland under the login screen: no keys, no animations, one program.

-- Keyboard layouts of the one who installed it, such as "us,de|,nodeadkeys|grp:alt_shift_toggle".
-- Another user could write into that file, so only what a layout can be made of counts.
local layout, variant, options = "us", "", ""
local file = io.open((os.getenv("AETHER_LOOK") or "/var/lib/aether-greeter/look") .. "/keyboard")
if file then
    local a, b, c = (file:read("l") or ""):match("^([%w_,%-]+)|([%w_,%-]*)|([%w_,:%-]*)$")
    if a then layout, variant, options = a, b, c end
    file:close()
end

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.config({
    input = {
        kb_layout = layout, kb_variant = variant, kb_options = options,
        numlock_by_default = true,
        touchpad = { tap_to_click = true },
    },
    general = { gaps_in = 0, gaps_out = 0, border_size = 0 },
    animations = { enabled = false },
    decoration = { blur = { enabled = false }, shadow = { enabled = false } },
    misc = {
        disable_hyprland_logo = true, disable_splash_rendering = true, background_color = "rgb(000000)",
        -- start-hyprland would start another one after a crash, with keys that open a terminal
        disable_watchdog_warning = true,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})
hl.on("hyprland.start", function()
    -- start.sh looks for that file: without it, something went wrong
    hl.exec_cmd('qs -p "$AETHER_GREETER/greeter.qml" && : > "$XDG_RUNTIME_DIR/aether-login-done"; hyprctl dispatch "hl.dsp.exit()"')
end)
