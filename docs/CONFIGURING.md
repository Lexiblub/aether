# Configuring Aether

Everything Aether does is driven by a single file:

```
~/.config/aether/config.json
```

It **hot-reloads** — save the file and the shell updates instantly, no restart.
The graphical settings app (`aether settings`, or `Super + ,`) edits this exact
file, so you never *have* to touch JSON. But it's all here if you prefer.

> Tip: keep a backup. `cp ~/.config/aether/config.json ~/.config/aether/config.json.bak`

## Top-level sections

### `appearance`

| Key | Type | Default | Notes |
|---|---|---|---|
| `scheme` | string | `"catppuccin-mocha"` | A preset name or `"dynamic"` (Material You from wallpaper) |
| `darkMode` | bool | `true` | Used when generating dynamic schemes |
| `rounding` | number | `1.0` | Global corner-radius multiplier |
| `spacing` | number | `1.0` | Global gap/padding multiplier |
| `fontScale` | number | `1.0` | Multiplies every font size |
| `animationSpeed` | number | `1.0` | `0` disables all animations |
| `panelOpacity` | number | `0.85` | Background opacity of panels (blur shows through) |
| `fontFamily` | string | `"Inter"` | Interface font |
| `monoFontFamily` | string | `"JetBrainsMono Nerd Font"` | Monospace font |

Bundled schemes: `catppuccin-mocha`, `catppuccin-latte`, `gruvbox-dark`, `nord`,
`tokyonight`, `rose-pine`, plus `dynamic`. Add your own by dropping a JSON file
with the same keys into `~/.local/share/aether/themes/` and adding its name to
the presets list (or just set it as the active `scheme`).

### `bar`

| Key | Type | Default |
|---|---|---|
| `position` | `"left"` \| `"right"` \| `"top"` \| `"bottom"` | `"left"` |
| `floating` | bool | `false` |
| `size` | number (px) | `44` |
| `showWorkspaces` | bool | `true` |
| `workspaceCount` | number | `5` |
| `showActiveWindow` | bool | `true` |
| `showMedia` | bool | `true` |
| `showTray` | bool | `true` |
| `showClock` | bool | `true` |
| `clock24h` | bool | `true` |
| `showStatusIcons` | bool | `true` |
| `showBattery` | bool | `true` |

### `launcher`
`maxResults` (8), `width` (560), `showActions` (true).

### `notifs`
`popupTimeout` ms (5000), `maxVisible` (4), `actionOnClick` (true).

### `osd`
`timeout` ms (1500).

### `wallpaper`
`directory` — where `aether wallpaper -r` and the random action pick from.
Defaults to `~/Pictures/Wallpapers`. `~` is expanded.

### `weather` (opt-in network)
| Key | Default | Notes |
|---|---|---|
| `enabled` | `false` | Off until you turn it on |
| `locationName` | `""` | Set via Settings → Weather search |
| `latitude` / `longitude` | `""` | Explicit coordinates — no IP geolocation |
| `fahrenheit` | `false` | |

### `ai` (opt-in)
| Key | Default | Notes |
|---|---|---|
| `enabled` | `false` | |
| `provider` | `"ollama"` | `ollama` (local) \| `anthropic` \| `openai` |
| `ollamaUrl` | `http://127.0.0.1:11434` | |
| `ollamaModel` | `"llama3.2"` | |
| `anthropicModel` | `"claude-opus-4-8"` | |
| `openaiModel` | `"gpt-4o-mini"` | |
| `systemPrompt` | … | Prepended to every conversation |

Cloud API keys are **not** stored here — they live in the system keyring. Add
them in Settings → AI, or via `scripts/ai-key.sh set anthropic` (reads the key
from stdin).

### `clipboard`
`maxItems` (200). History is provided by `cliphist`; password-manager entries
are filtered out before storage (see [SECURITY.md](../SECURITY.md)).

### `lock`
`showClock` (true), `blurWallpaper` (true).

### `session`
`confirmActions` (true) — destructive power actions need a second click.
`logoutCommand` (`"hyprctl dispatch exit"`).

### `security`
`captureNotifications` (true) — visible notification on every capture.
`lockBeforeSuspend` (true) — lock before the system sleeps.

## Per-monitor and advanced tweaks

Hyprland-side integration lives in `~/.config/aether/hypr/` — `binds.conf`,
`rules.conf`, `exec.conf`, `hypridle.conf`. These are plain Hyprland config and
yours to edit; Aether only ever appends a single `source` line to your
`hyprland.conf`.

## Resetting

Delete `~/.config/aether/config.json` and restart the shell — it regenerates
from defaults. Your themes and keyring entries are untouched.
