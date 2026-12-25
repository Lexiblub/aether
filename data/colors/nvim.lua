-- Written by Aether, which overwrites this file. To use it: vim.cmd.colorscheme("aether")
local c = {
    bg = "{{surface}}", low = "{{surfaceContainerLow}}", raised = "{{surfaceContainer}}", high = "{{surfaceContainerHigh}}", highest = "{{surfaceContainerHighest}}",
    fg = "{{onSurface}}", dim = "{{onSurfaceVariant}}", faint = "{{outline}}", line = "{{outlineVariant}}",
    accent = "{{primary}}", on_accent = "{{onPrimary}}", second = "{{secondary}}", third = "{{tertiary}}",
    red = "{{color1}}", green = "{{color2}}", yellow = "{{color3}}", blue = "{{color4}}", purple = "{{color5}}", cyan = "{{color6}}",
}
vim.cmd.highlight("clear")
vim.o.background = "{{mode}}"
vim.g.colors_name = "aether"

local groups = {
    Normal = { fg = c.fg, bg = c.bg }, NormalFloat = { fg = c.fg, bg = c.raised }, FloatBorder = { fg = c.faint, bg = c.raised }, FloatTitle = { fg = c.accent, bg = c.raised, bold = true },
    Cursor = { fg = c.on_accent, bg = c.accent }, CursorLine = { bg = c.raised }, CursorColumn = { bg = c.raised }, ColorColumn = { bg = c.raised }, CursorLineNr = { fg = c.accent, bold = true }, LineNr = { fg = c.faint },
    SignColumn = { fg = c.faint }, Folded = { fg = c.dim, bg = c.raised }, FoldColumn = { fg = c.faint }, WinSeparator = { fg = c.line }, NonText = { fg = c.line }, SpecialKey = { fg = c.line }, Whitespace = { fg = c.line }, EndOfBuffer = { fg = c.bg },
    Visual = { bg = c.highest }, Search = { fg = c.bg, bg = c.yellow }, IncSearch = { fg = c.on_accent, bg = c.accent }, CurSearch = { fg = c.on_accent, bg = c.accent }, MatchParen = { fg = c.accent, bold = true, underline = true },
    StatusLine = { fg = c.fg, bg = c.high }, StatusLineNC = { fg = c.faint, bg = c.low }, TabLine = { fg = c.dim, bg = c.low }, TabLineFill = { bg = c.low }, TabLineSel = { fg = c.on_accent, bg = c.accent }, WinBar = { fg = c.dim }, WinBarNC = { fg = c.faint },
    Pmenu = { fg = c.fg, bg = c.high }, PmenuSel = { fg = c.on_accent, bg = c.accent }, PmenuSbar = { bg = c.high }, PmenuThumb = { bg = c.faint }, WildMenu = { fg = c.on_accent, bg = c.accent },
    ErrorMsg = { fg = c.red }, WarningMsg = { fg = c.yellow }, ModeMsg = { fg = c.dim }, MoreMsg = { fg = c.green }, Question = { fg = c.green }, Title = { fg = c.accent, bold = true }, Directory = { fg = c.blue }, Conceal = { fg = c.faint },
    Comment = { fg = c.faint, italic = true }, Constant = { fg = c.third }, String = { fg = c.green }, Character = { fg = c.green }, Number = { fg = c.third }, Boolean = { fg = c.third }, Identifier = { fg = c.fg }, Function = { fg = c.blue },
    Statement = { fg = c.purple }, Operator = { fg = c.cyan }, PreProc = { fg = c.purple }, Type = { fg = c.yellow }, Special = { fg = c.accent }, Delimiter = { fg = c.dim }, Underlined = { fg = c.blue, underline = true }, Todo = { fg = c.on_accent, bg = c.accent, bold = true }, Error = { fg = c.red },
    DiffAdd = { fg = c.green, bg = c.raised }, DiffChange = { fg = c.yellow, bg = c.raised }, DiffDelete = { fg = c.red, bg = c.raised }, DiffText = { fg = c.bg, bg = c.yellow }, Added = { fg = c.green }, Changed = { fg = c.yellow }, Removed = { fg = c.red },
    DiagnosticError = { fg = c.red }, DiagnosticWarn = { fg = c.yellow }, DiagnosticInfo = { fg = c.blue }, DiagnosticHint = { fg = c.cyan }, DiagnosticOk = { fg = c.green },
    DiagnosticUnderlineError = { sp = c.red, undercurl = true }, DiagnosticUnderlineWarn = { sp = c.yellow, undercurl = true }, DiagnosticUnderlineInfo = { sp = c.blue, undercurl = true }, DiagnosticUnderlineHint = { sp = c.cyan, undercurl = true },
    SpellBad = { sp = c.red, undercurl = true }, SpellCap = { sp = c.yellow, undercurl = true }, SpellRare = { sp = c.purple, undercurl = true }, SpellLocal = { sp = c.cyan, undercurl = true },
    ["@variable"] = { fg = c.fg }, ["@variable.builtin"] = { fg = c.red }, ["@variable.member"] = { fg = c.cyan }, ["@property"] = { fg = c.cyan }, ["@constructor"] = { fg = c.yellow }, ["@module"] = { fg = c.yellow }, ["@tag"] = { fg = c.red },
    ["@markup.heading"] = { fg = c.accent, bold = true }, ["@markup.link"] = { fg = c.blue, underline = true }, ["@markup.raw"] = { fg = c.green }, ["@markup.list"] = { fg = c.red },
}
for name, look in pairs(groups) do vim.api.nvim_set_hl(0, name, look) end

for i, color in ipairs({ "{{color0}}", "{{color1}}", "{{color2}}", "{{color3}}", "{{color4}}", "{{color5}}", "{{color6}}", "{{color7}}", "{{color8}}", "{{color9}}", "{{color10}}", "{{color11}}", "{{color12}}", "{{color13}}", "{{color14}}", "{{color15}}" }) do
    vim.g["terminal_color_" .. (i - 1)] = color
end
