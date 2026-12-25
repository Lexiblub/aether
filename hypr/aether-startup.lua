-- Aether: what starts with the session.

local aether = require("aether-keys").cli

hl.on("hyprland.start", function()
    hl.exec_cmd(aether .. " daemon")
    hl.exec_cmd(aether .. " autostart")     -- what you chose in Settings -> Apps
end)

hl.config({
    misc = {
        -- If the shell crashes while the screen is locked, let its replacement
        -- take over the lock. The session stays locked in between.
        allow_session_lock_restore = true,
        -- Hyprland tells you after this many milliseconds that the lock screen died. A busy
        -- laptop can need longer than its usual second, right after waking up for example.
        lockdead_screen_delay = 5000,

        -- Aether turns the screen off when you are away. Any key or the
        -- touchpad brings it back, even if the shell is not running.
        key_press_enables_dpms = true,
        mouse_move_enables_dpms = true,
    },
})
