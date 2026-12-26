-- Aether: how its keys share the keyboard with yours. The keys themselves are
-- in aether-binds.lua; there is nothing to configure here.
--
-- Hyprland runs every bind there is for a key. If both Aether and your config
-- used Super+C, one press would close the window and open the control center.
-- So Aether watches the binds that your config adds after its own. When one of
-- them wants a key that Aether holds, Aether lets go of that key.

local M = {}

-- install.sh puts the command in ~/.local/bin, a package in /usr/bin
M.cli = "aether"
do
    local path = os.getenv("HOME") .. "/.local/bin/aether"
    local file = io.open(path)
    if file then
        file:close()
        M.cli = path
    end
end

local hl_bind = hl.bind
local actions = {}   -- every action, in the order of aether-binds.lua
local held = {}      -- key id -> the action that holds it
local yours = {}     -- key id -> true if your config uses it

-- "SUPER + c" and "Super+C" are the same key
local function id(bind)
    local key = bind.keycode ~= 0 and "code:" .. bind.keycode or bind.key:lower()
    return bind.modmask .. " " .. key
end

local function hold(action, keys)
    local bind = hl_bind(keys, action.dispatcher, action.options)
    local key = id(bind)
    if yours[key] then
        bind:remove()
        return false
    end
    action.bind, action.key, action.keys = bind, key, keys
    held[key] = action
    return true
end

local function let_go(action)
    held[action.key] = nil
    action.bind:remove()
    action.bind, action.key, action.keys = nil, nil, nil
    local spare = action.spare
    action.spare = nil
    if spare then hold(action, spare) end
end

local function add(keys, what, dispatcher, options, spare)
    options = options or {}
    options.description = "Aether: " .. what
    local action = { what = what, wanted = keys, dispatcher = dispatcher, options = options, spare = spare }
    actions[#actions + 1] = action
    hold(action, keys)
end

local function with_ctrl(keys)
    return "CTRL + " .. keys
end

function M.panel(keys, name, what)
    add(keys, what, hl.dsp.global("aether:" .. name), nil, with_ctrl(keys))
end

function M.run(keys, command, what)
    add(keys, what, hl.dsp.exec_cmd(M.cli .. " " .. command), nil, with_ctrl(keys))
end

-- Something that Hyprland does by itself: a dispatcher or a Lua function
function M.direct(keys, what, dispatcher, options)
    add(keys, what, dispatcher, options, with_ctrl(keys))
end

-- A modifier alone: when it is let go, and no other key was pressed with it
function M.tap(keys, name, what)
    -- A moment later: right now Hyprland would tell the shell that a key was let go
    add(keys, what, function()
        hl.timer(function() hl.dispatch(hl.dsp.global("aether:" .. name)) end, { timeout = 10, type = "oneshot" })
    end, { release = true })
end

function M.hardware(key, name, what, options)
    options = options or {}
    options.locked = true
    add(key, what, hl.dsp.global("aether:" .. name), options)
end

-- For 'aether keys': one line per action, "what <tab> wanted <tab> actual"
function M.save(path)
    local file = assert(io.open(path, "w"))
    for _, action in ipairs(actions) do
        -- .enabled is nil once your config has removed the bind with hl.unbind
        local works = action.bind and action.bind.enabled
        file:write(action.what, "\t", action.wanted, "\t", works and action.keys or "", "\n")
    end
    file:close()
end

-- Hyprland blames the line that called hl.bind. Calling it from a chunk that
-- carries your file name and line number keeps a typo in your config reported
-- where it is, and not in this file.
local function bind_for(caller, ...)
    if not caller or caller.currentline < 1 then return hl_bind(...) end
    local lines = ("\n"):rep(caller.currentline - 1)
    local call = load(lines .. "local bind = ...; return function(...) return (bind(...)) end", caller.source, "t", {})
    return call(hl_bind)(...)
end

function hl.bind(...)
    local bind = bind_for(debug.getinfo(2, "Sl"), ...)
    pcall(function()
        if bind.submap ~= "" then return end   -- only active in that submap
        local key = id(bind)
        yours[key] = true
        if held[key] then let_go(held[key]) end
    end)
    return bind
end

return M
