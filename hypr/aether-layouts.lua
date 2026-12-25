-- Aether: more ways to arrange windows, besides Hyprland's own dwindle, master,
-- scrolling and monocle. Use one for a workspace in the window menu (Super + X), or for
-- all of them with hl.config({ general = { layout = "lua:grid" } }).

-- Everything the same size, in rows and columns
hl.layout.register("grid", {
    recalculate = function(ctx)
        local n = #ctx.targets
        if n == 0 then return end
        local wide = ctx.area.w >= ctx.area.h
        local cols = math.ceil(math.sqrt(n))
        if not wide then cols = math.max(1, math.floor(math.sqrt(n))) end
        local rows = math.ceil(n / cols)
        for i, target in ipairs(ctx.targets) do
            local row = math.floor((i - 1) / cols)
            local in_row = row == rows - 1 and n - row * cols or cols      -- the last row fills the width
            local col = (i - 1) % cols
            target:place({
                x = ctx.area.x + col * ctx.area.w / in_row,
                y = ctx.area.y + row * ctx.area.h / rows,
                w = ctx.area.w / in_row,
                h = ctx.area.h / rows,
            })
        end
    end,
})

-- One in the middle to work in, the others left and right of it
hl.layout.register("center", {
    recalculate = function(ctx)
        local n = #ctx.targets
        if n == 0 then return end
        local a = ctx.area
        if n == 1 then ctx.targets[1]:place(a) return end
        if n == 2 then
            for i, target in ipairs(ctx.targets) do target:place(ctx:column(i, 2)) end
            return
        end
        local main, side = a.w * 0.5, a.w * 0.25
        ctx.targets[1]:place({ x = a.x + side, y = a.y, w = main, h = a.h })
        local left, right = math.floor(n / 2), math.floor((n - 1) / 2)
        for i = 2, n do
            local on_left = i % 2 == 0
            local count = on_left and left or right
            local place = math.floor((i - 2) / 2)
            ctx.targets[i]:place({
                x = on_left and a.x or a.x + side + main, y = a.y + place * a.h / count,
                w = side, h = a.h / count,
            })
        end
    end,
})
