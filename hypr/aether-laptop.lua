-- Aether: gestures on the touchpad, and what happens when the lid closes or the laptop is
-- folded into a tablet.
--
-- Three fingers sideways go to the next workspace, up to the overview, down puts the
-- window away. Four fingers up open the launcher, down shows the desktop. A gesture in
-- your own config counts more than these. The settings app switches them off.

local setting = require("aether-tools").setting

local function read(path)
    local file = io.open(path)
    if not file then return "" end
    local text = file:read("a") or ""
    file:close()
    return text
end

local function shell(action)
    return function() hl.dispatch(hl.dsp.global("aether:" .. action)) end
end

-- What your own config uses. This file is read before it, so it sees all of them.
local yours = {}
local hl_gesture = hl.gesture
function hl.gesture(gesture)
    if type(gesture) == "table" then yours[#yours + 1] = gesture end
    return hl_gesture(gesture)
end

local parts = { swipe = { "left", "right", "up", "down" }, horizontal = { "left", "right" }, vertical = { "up", "down" } }

local function taken(gesture)
    for _, other in ipairs(yours) do
        if other.fingers == gesture.fingers and (other.mods or "") == "" then
            for _, a in ipairs(parts[other.direction] or { other.direction }) do
                for _, b in ipairs(parts[gesture.direction] or { gesture.direction }) do
                    if a == b then return true end
                end
            end
        end
    end
end

local function gestures()
    if setting("gestures") == "false" then return end
    for _, gesture in ipairs({
        { fingers = 3, direction = "horizontal", action = "workspace" },
        { fingers = 3, direction = "up", action = shell("overview") },
        { fingers = 3, direction = "down", action = shell("minimize") },
        { fingers = 4, direction = "up", action = shell("launcher") },
        { fingers = 4, direction = "down", action = shell("showDesktop") },
    }) do
        if not taken(gesture) then hl_gesture(gesture) end
    end
end

------------------------------------------------------------------ the lid ------

local function lid_closed()
    for _, name in ipairs({ "LID", "LID0", "LID1", "LIDD", "LIDB" }) do
        if read("/proc/acpi/button/lid/" .. name .. "/state"):find("closed") then return true end
    end
    return false
end

-- With another screen, a closed laptop keeps running, and nobody sees its own screen.
-- Without another one it goes to sleep, which systemd takes care of.
local function lid(closed)
    if setting("lidOff") == "false" then return end
    local own, others = nil, 0
    for _, screen in ipairs(hl.get_monitors()) do
        if screen.name:find("^eDP") or screen.name:find("^LVDS") or screen.name:find("^DSI") then own = screen else others = others + 1 end
    end
    if closed and own and others > 0 then
        hl.monitor({ output = own.name, disabled = true })
    elseif not closed and not own then
        hl.exec_cmd("hyprctl reload")
    end
end

------------------------------------------------------------------ the hinge ----

-- A 2-in-1 says when it is folded into a tablet. The shell reads this note
local function tablet(folded)
    local note = io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/aether-tablet", "w")
    if note then note:write(folded and "1" or "0") note:close() end
end

hl.on("config.reloaded", function()
    gestures()
    for _, device in ipairs(hl.get_devices()) do
        if device.type == "switch" and device.name:lower():find("tablet") then
            hl.bind("switch:on:" .. device.name, function() tablet(true) end, { locked = true, description = "Tablet mode" })
            hl.bind("switch:off:" .. device.name, function() tablet(false) end, { locked = true, description = "Laptop mode" })
        end
        if device.type == "switch" and device.name:lower():find("lid") then
            hl.bind("switch:on:" .. device.name, function() lid(true) end, { locked = true, description = "Laptop screen off if there is another one" })
            hl.bind("switch:off:" .. device.name, function() lid(false) end, { locked = true, description = "Laptop screen on" })
        end
    end
    if lid_closed() then lid(true) end
end)

-- Also after a reload: maybe you switched it on just now. Without screens, Hyprland still starts
-- or only checks the config, and that crashes with a timer
local function settle() hl.timer(require("aether-tools").settle_workspaces, { timeout = 400, type = "oneshot" }) end
hl.on("monitor.added", settle)
if #hl.get_monitors() > 0 then settle() end

-- The other screen was unplugged while the lid is closed
hl.on("monitor.removed", function()
    if #hl.get_monitors() == 0 then hl.exec_cmd("hyprctl reload") end
end)

----------------------------------------------- the keyboard on the screen ----

-- A new floating window goes above the keyboard. If it is taller than the rest of the screen,
-- Hyprland cuts off its upper end, with the title and the buttons. The lower end can wait
local moved = {}
hl.on("window.open", function(window)
    local screen = window and window.floating and window.monitor
    if not screen or window.at.y >= screen.y or screen.reserved.bottom < 150 then return end
    local top = screen.y + screen.reserved.top + 6
    hl.dispatch(hl.dsp.window.move({ window = "address:" .. window.address, x = window.at.x, y = top }))
    moved[window.address] = top
end)

-- Without the keyboard there is room for all of it
hl.on("layer.closed", function(layer)
    if not layer or layer.namespace ~= "aether-keyboard" then return end
    hl.timer(function()
        for address, top in pairs(moved) do
            local window = hl.get_window("address:" .. address)
            if window and window.at.y == top then hl.dispatch(hl.dsp.window.center({ window = "address:" .. address })) end
        end
        moved = {}
    end, { timeout = 200, type = "oneshot" })
end)
