-- Aether: its keys.
--
-- If your own config binds one of these keys, your bind wins and Aether's
-- action moves to the same key with Ctrl added. Run 'aether keys' to see where
-- everything ended up.
--
--   panel(keys, name, what)      a part of the shell (see 'aether keys --names')
--   run(keys, command, what)     an 'aether' command
--   direct(keys, what, action)   something Hyprland does without the shell
--   hardware(key, name, what)    a special key on the keyboard; also works on
--                                the lock screen, and never moves elsewhere

local keys = require("aether-keys")
local panel, run, direct, hardware = keys.panel, keys.run, keys.direct, keys.hardware
local tools = require("aether-tools")

panel("SUPER + Space",  "launcher",      "Launcher")
panel("SUPER + ALT + Space", "apps",     "All apps as large icons")
panel("SUPER + C",      "controlcenter", "Control center")
panel("SUPER + V",      "clipboard",     "Clipboard history")
panel("SUPER + Period", "emoji",         "Emoji picker")
panel("SUPER + A",      "assistant",     "AI assistant")
panel("SUPER + Comma",  "settings",      "Settings")
panel("SUPER + Escape", "session",       "Power menu")
panel("SUPER + L",      "lock",          "Lock the screen")
panel("SUPER + N",      "dnd",           "Do not disturb")
panel("SUPER + K",      "keys",          "Show all keys")
panel("SUPER + D",      "dashboard",     "Calendar, to-do, timers and notes")
panel("SUPER + O",      "keyboard",      "Keyboard on the screen")
panel("SUPER + P",      "screens",       "Second screen or projector")
panel("SUPER + Return", "terminal",      "Terminal")
panel("SUPER + SHIFT + W",     "wallpaper", "Wallpaper and colors")
panel("CTRL + SHIFT + Escape", "tasks",     "Task manager")

-- The Super key alone, if you switched that on in the settings (Launcher)
if tools.setting("superKey") == "true" then
    keys.tap("SUPER + Super_L", "launcher", "Launcher")
end

-- Windows and workspaces
panel("SUPER + Tab",       "overview",     "All workspaces at once")
panel("SUPER + Y",         "jump",         "Jump to a window by its letter")
panel("SUPER + U",         "pointerKeys",  "Steer the pointer with the keys")
panel("SUPER + Z",         "reopen",       "Open the last closed app again")
panel("SUPER + SHIFT + P", "swapScreens",  "Swap what the screens show")
panel("SUPER + X",         "windowMenu",   "What to do with this window")
panel("SUPER + H",         "minimize",     "Put the window away")
panel("SUPER + SHIFT + H", "restore",      "Bring the last window back")
panel("SUPER + SHIFT + D", "showDesktop",  "Show the desktop, and go back")
panel("SUPER + S",         "scratchpad",   "Scratchpad")
panel("SUPER + ALT + S",   "toScratchpad", "Move the window to the scratchpad")
panel("SUPER + code:49",   "dropdown",     "Drop-down terminal")
panel("SUPER + G",         "group",        "Group windows like tabs, or take them apart")
panel("SUPER + SHIFT + Space", "nextLayout", "Arrange the windows differently")
panel("SUPER + SHIFT + F", "focusMode",    "Focus mode")

direct("ALT + Tab",         "Next window",     function() tools.switch(false) end, { repeating = true })
direct("ALT + SHIFT + Tab", "Previous window", function() tools.switch(true) end,  { repeating = true })

direct("ALT + code:49",     "Next window of the same app", tools.next_of_app)

direct("SUPER + equal", "Magnify the screen",      function() tools.zoom(0.35) end,  { repeating = true })
direct("SUPER + minus", "Magnify the screen less", function() tools.zoom(-0.26) end, { repeating = true })

for _, side in ipairs({ "left", "right", "up", "down" }) do
    direct("SUPER + SHIFT + " .. side, "Move the window " .. side, hl.dsp.window.move({ direction = side }))
end
for side, by in pairs({ left = { -40, 0 }, right = { 40, 0 }, up = { 0, -40 }, down = { 0, 40 } }) do
    direct("SUPER + CTRL + " .. side, "Resize the window " .. side, hl.dsp.window.resize({ x = by[1], y = by[2], relative = true }), { repeating = true })
end

-- Pictures of the screen
panel("SUPER + SHIFT + S",       "screenshot",       "Screenshot of a part or a window")
panel("Print",                   "screenshot",       "Screenshot of a part or a window")
panel("SUPER + SHIFT + ALT + S", "screenshotScreen", "Screenshot of the screen")
panel("SHIFT + Print",           "screenshotScreen", "Screenshot of the screen")
panel("ALT + Print",             "screenshotWindow", "Screenshot of the window")
panel("SUPER + SHIFT + T",       "readText",         "Copy text from the screen")
panel("SUPER + SHIFT + R",       "record",           "Start or stop a screen recording")
panel("SUPER + SHIFT + C",       "pickColor",        "Color picker")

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

-- Other special keys. A key that your laptop does not have does nothing.
hardware("XF86TouchpadToggle", "touchpad",      "Touchpad on or off")
hardware("XF86Display",        "screens",       "Second screen or projector")
hardware("XF86Calculator",     "launcher",      "Launcher, which also calculates")
hardware("XF86Search",         "launcher",      "Launcher")
hardware("XF86Tools",          "settings",      "Settings")
hardware("XF86Explorer",       "files",         "Files")
hardware("XF86HomePage",       "browser",       "Web browser")
hardware("XF86Mail",           "mail",          "Mail")
hardware("XF86PowerOff",       "powerButton",   "Power menu, or what you chose for the power button")
hardware("Caps_Lock",          "capsLock",      "Say whether Caps Lock is on", { non_consuming = true, ignore_mods = true })
