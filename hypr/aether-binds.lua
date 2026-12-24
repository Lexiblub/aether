-- Aether: its keys.
--
-- If your own config binds one of these keys, your bind wins and Aether's
-- action moves to the same key with Ctrl added. Run 'aether keys' to see where
-- everything ended up.
--
--   panel(keys, name, what)      a part of the shell (see 'aether keys --names')
--   run(keys, command, what)     an 'aether' command
--   hardware(key, name, what)    a special key on the keyboard; also works on
--                                the lock screen, and never moves elsewhere

local keys = require("aether-keys")
local panel, run, hardware = keys.panel, keys.run, keys.hardware

panel("SUPER + Space",  "launcher",      "Launcher")
panel("SUPER + C",      "controlcenter", "Control center")
panel("SUPER + V",      "clipboard",     "Clipboard history")
panel("SUPER + Period", "emoji",         "Emoji picker")
panel("SUPER + A",      "assistant",     "AI assistant")
panel("SUPER + Comma",  "settings",      "Settings")
panel("SUPER + Escape", "session",       "Power menu")
panel("SUPER + L",      "lock",          "Lock the screen")
panel("SUPER + N",      "dnd",           "Do not disturb")

run("SUPER + SHIFT + S",       "shot region",   "Screenshot of a region")
run("SUPER + SHIFT + ALT + S", "shot screen",   "Screenshot of the screen")
run("SUPER + SHIFT + R",       "record toggle", "Start or stop a screen recording")
run("SUPER + SHIFT + C",       "pick",          "Color picker")

hardware("XF86AudioRaiseVolume",  "volumeUp",       "Volume up",       { repeating = true })
hardware("XF86AudioLowerVolume",  "volumeDown",     "Volume down",     { repeating = true })
hardware("XF86AudioMute",         "volumeMute",     "Mute")
hardware("XF86AudioMicMute",      "micMute",        "Mute the microphone")
hardware("XF86AudioPlay",         "mediaToggle",    "Play or pause")
hardware("XF86AudioPause",        "mediaToggle",    "Play or pause")
hardware("XF86AudioNext",         "mediaNext",      "Next track")
hardware("XF86AudioPrev",         "mediaPrev",      "Previous track")
hardware("XF86MonBrightnessUp",   "brightnessUp",   "Brighter screen", { repeating = true })
hardware("XF86MonBrightnessDown", "brightnessDown", "Darker screen",   { repeating = true })

-- Keyboard light. Many laptops switch it themselves and never send these keys;
-- Aether shows the new level either way.
hardware("XF86KbdBrightnessUp",   "kbdLightUp",     "Brighter keyboard light")
hardware("XF86KbdBrightnessDown", "kbdLightDown",   "Darker keyboard light")
hardware("XF86KbdLightOnOff",     "kbdLightToggle", "Keyboard light on or off")

-- The rotation lock button that some 2-in-1s have.
hardware("XF86RotationLockToggle", "autoRotate",    "Automatic rotation on or off")
