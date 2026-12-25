-- Aether: small helpers that run inside Hyprland. The shell calls them, for example
--   hyprctl eval "require('aether-tools').zoom(0.5)"

local M = {}

-- What the settings app wrote: "true", "false", a number or nil. Lua has no JSON, but the
-- names that Aether asks for here are only once in there.
function M.setting(name)
    local file = io.open((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/aether/config.json")
    if not file then return nil end
    local text = file:read("a") or ""
    file:close()
    return text:match('"' .. name .. '"%s*:%s*([%w.-]+)')
end

---------------------------------------------------------------- options --------

-- { ["general.gaps_in"] = 5 } the way hl.config wants it: { general = { gaps_in = 5 } }
local function nested(options)
    local out = {}
    for path, value in pairs(options) do
        local place = out
        local parts = {}
        for part in path:gmatch("[^.]+") do parts[#parts + 1] = part end
        for i = 1, #parts - 1 do
            place[parts[i]] = place[parts[i]] or {}
            place = place[parts[i]]
        end
        place[parts[#parts]] = value
    end
    return out
end

function M.set(options)
    hl.config(nested(options))
end

-- Some features change options for a while, such as game mode. Several can do it at
-- once: the last one wins, and release() puts back what is right without it.
local layers = {}       -- { name, options }, the newest last
local before = {}       -- what each option was before all of them

local function settle(paths)
    local now = {}
    for path in pairs(paths) do
        local wanted = false
        now[path] = before[path]
        for _, layer in ipairs(layers) do
            if layer.options[path] ~= nil then
                now[path] = layer.options[path]
                wanted = true
            end
        end
        if not wanted then before[path] = nil end
    end
    M.set(now)
end

function M.override(name, options)
    M.release(name)
    for path in pairs(options) do
        if before[path] == nil then before[path] = hl.get_config(path) end
    end
    table.insert(layers, { name = name, options = options })
    settle(options)
end

function M.release(name)
    for i, layer in ipairs(layers) do
        if layer.name == name then
            table.remove(layers, i)
            return settle(layer.options)
        end
    end
end

--------------------------------------------------------------- magnifier -------

function M.zoom(step)
    local now = tonumber(hl.get_config("cursor.zoom_factor")) or 1
    local to = math.max(1, math.min(10, now + step * now))
    if step == 0 or to < 1.05 then to = 1 end
    M.set({ ["cursor.zoom_factor"] = to })
end

----------------------------------------------------------------- windows -------

-- Shows an empty workspace, and the second time what was there before
local came_from
function M.show_desktop()
    local here = hl.get_active_workspace()
    if here and here.windows == 0 and came_from then
        hl.dispatch(hl.dsp.focus({ workspace = came_from }))
        came_from = nil
    elseif here and here.windows > 0 then
        came_from = here.addressable_name or here.name
        hl.dispatch(hl.dsp.focus({ workspace = "empty" }))
    end
end

-- A workspace that lies on top of the others. part: how much of the height it covers
function M.scratchpad(name, command, part)
    local place = "special:" .. name
    local screen = hl.get_active_monitor()
    if part < 1 and screen then
        local h = (screen.transform % 2 == 1 and screen.width or screen.height) / screen.scale
        hl.workspace_rule({ workspace = place, gaps_out = { top = 6, left = 60, right = 60, bottom = math.floor(h * (1 - part)) }, animation = "slidevert" })
    end
    local shown = hl.get_active_special_workspace()
    local there = hl.get_workspace(place)
    hl.dispatch(hl.dsp.workspace.toggle_special(name))
    if command ~= "" and not (shown and shown.name == place) and not (there and there.windows > 0) then
        hl.exec_cmd(command, { workspace = place })
    end
end

-- A small window in the corner that stays on top, on every workspace
function M.corner_window(address)
    local window = hl.get_window(address and "address:" .. address or "activewindow")
    if not window then return end
    local target = "address:" .. window.address
    if window.pinned then
        hl.dispatch(hl.dsp.window.pin({ window = target }))
        hl.dispatch(hl.dsp.window.float({ window = target, action = "disable" }))
        return
    end
    local screen = window.monitor
    local w, h = screen.width / screen.scale, screen.height / screen.scale
    if screen.transform % 2 == 1 then w, h = h, w end
    local width = math.floor(math.max(320, w * 0.28))
    local height = math.floor(width * 9 / 16)
    hl.dispatch(hl.dsp.window.float({ window = target, action = "enable" }))
    hl.dispatch(hl.dsp.window.resize({ window = target, x = width, y = height }))
    hl.dispatch(hl.dsp.window.move({ window = target, x = math.floor(screen.x + w - width - 24), y = math.floor(screen.y + h - height - 24) }))
    hl.dispatch(hl.dsp.window.pin({ window = target }))
end

-- Floating windows that ended up outside of every screen, for example because one
-- was unplugged
function M.rescue()
    for _, window in ipairs(hl.get_windows({ floating = true })) do
        local x, y = window.at.x + window.size.x / 2, window.at.y + window.size.y / 2
        if not hl.get_monitor_at(x, y) then
            hl.dispatch(hl.dsp.window.center({ window = "address:" .. window.address }))
        end
    end
end

function M.close_all()
    local here = hl.get_active_workspace()
    for _, window in ipairs(here and hl.get_workspace_windows(here) or {}) do
        hl.dispatch(hl.dsp.window.close({ window = "address:" .. window.address }))
    end
end

-- The next window of the same app, like Alt + Tab but only among those
function M.next_of_app()
    local here, next = hl.get_active_window(), nil
    for _, window in ipairs(here and hl.get_windows({ mapped = true }) or {}) do
        -- The one that was in use the longest time ago, so that each has its turn
        if window.class == here.class and window.address ~= here.address and not window.hidden
            and (not next or window.focus_history_id > next.focus_history_id) then next = window end
    end
    if next then hl.dispatch(hl.dsp.focus({ window = "address:" .. next.address })) end
end

---------------------------------------- each screen with its own workspaces -----

-- If you switched that on, the first screen has 1 to 10, the second one 11 to 20 and so on.
-- You see and press 1 to 10 on each. For your own config:
--   hl.bind("SUPER + 1", function() require("aether-tools").go(1) end)

-- The laptop's own screen is always the first one, also without the others
local function screens()
    local list = hl.get_monitors()
    local function place(s) return s.name:find("^eDP") or s.name:find("^LVDS") or s.name:find("^DSI") end
    table.sort(list, function(a, b)
        local own, other = place(a) and 0 or 1, place(b) and 0 or 1
        if own ~= other then return own < other end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)
    return list
end

local function workspace(n)
    local here = hl.get_active_monitor()
    if here and M.setting("ownWorkspaces") == "true" then
        for i, screen in ipairs(screens()) do
            if screen.id == here.id then return n + 10 * (i - 1) end
        end
    end
    return n
end

function M.go(n) hl.dispatch(hl.dsp.focus({ workspace = workspace(n) })) end
function M.take(n) hl.dispatch(hl.dsp.window.move({ workspace = workspace(n) })) end

-- A new screen gets the next free workspace from Hyprland. This gives it one of its own
function M.settle_workspaces()
    if M.setting("ownWorkspaces") ~= "true" then return end
    local here = hl.get_active_monitor()
    for i, screen in ipairs(screens()) do
        local shown, first = screen.active_workspace, 10 * (i - 1) + 1
        if shown and shown.windows == 0 and (shown.id < first or shown.id > first + 9) then
            hl.dispatch(hl.dsp.focus({ monitor = screen.name }))
            hl.dispatch(hl.dsp.focus({ workspace = first }))
        end
    end
    if here then hl.dispatch(hl.dsp.focus({ monitor = here.name })) end
end

--------------------------------------------------- a click without a mouse -----

-- The uppermost window at a place of the screen
local function window_at(x, y)
    local best, rank
    for _, window in ipairs(hl.get_windows({ mapped = true })) do
        local place = window.workspace
        if not window.hidden and place and (place.visible or window.pinned)
            and x >= window.at.x and x < window.at.x + window.size.x and y >= window.at.y and y < window.at.y + window.size.y then
            local above = (place.special and 4 or 0) + ((window.fullscreen or 0) > 0 and 2 or 0) + (window.floating and 1 or 0)
            above = above * 1000 - window.focus_history_id
            if not best or above > rank then best, rank = window, above end
        end
    end
    return best
end

local buttons = { left = "mouse:272", right = "mouse:273", middle = "mouse:274" }

function M.click(button, times)
    local at, here = hl.get_cursor_pos(), hl.get_active_window()
    local under = at and window_at(at.x, at.y)
    if under and not (here and here.address == under.address) then
        hl.dispatch(hl.dsp.focus({ window = "address:" .. under.address }))
        -- That can take the pointer along
        hl.dispatch(hl.dsp.cursor.move({ x = at.x, y = at.y }))
    end
    for _ = 1, times do
        hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = buttons[button] }))
    end
end

-- Presses the left button and holds it, or lets it go
function M.hold(down)
    hl.dispatch(hl.dsp.send_key_state({ mods = "", key = buttons.left, state = down and "down" or "up" }))
end

------------------------------------------------------------- Alt + Tab ---------

-- The switcher closes when you let go of Alt. If you are fast, that is before it
-- could even open. So this looks at the key itself, but only while you switch.
local watch
function M.switch(back)
    hl.dispatch(hl.dsp.global(back and "aether:switchBack" or "aether:switch"))
    if watch then return end
    watch = hl.timer(function()
        if hl.is_key_down("Alt_L") or hl.is_key_down("Alt_R") then return end
        watch:set_enabled(false)
        watch = nil
        hl.dispatch(hl.dsp.global("aether:switchDone"))
    end, { timeout = 30, type = "repeat" })
end

return M
