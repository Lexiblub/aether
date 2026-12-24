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
`tokyonight`, `rose-pine`, plus `dynamic`.

For colors of your own, edit the scheme in use, `~/.local/state/aether/scheme.json`. The
shell follows as you save. Picking a scheme in the settings replaces it, so keep a copy.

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
`logoutCommand` (`""`) — what "Log out" runs. Empty means: leave Hyprland. If you start
Hyprland with uwsm, for example, set it to `"uwsm stop"`.

### `security`
`lockBeforeSuspend` (true) — lock before the system sleeps, however that starts:
the menu, the lid, or because nobody is there.

### `power`

Settings → Power. A time of `0` means never.

| Key | Default | Notes |
|---|---|---|
| `saverOnBattery` | `true` | Power-saver profile while unplugged, and back to the one you had when plugged in |
| `lowBatteryWarnings` | `true` | At 20 %, 10 % and 5 % |
| `lockAfter` | `5` | Minutes without input |
| `screenOffAfter` | `6` | Minutes. On the lock screen it is always one minute |
| `sleepAfterOnBattery` | `10` | Minutes |
| `sleepAfterPluggedIn` | `30` | Minutes |

A program that asks to keep the screen on, such as a video player, puts all of this on
hold, and so does **Keep awake** in the control center. While music plays, the laptop
does not sleep, but the screen still turns off and locks.

**If you run a hypridle of your own, it stays in charge.** Aether notices it a few
seconds after login, and the last four settings then do nothing. To use them, remove
hypridle from your autostart and log in again. You do not have to start hypridle
yourself: Aether runs it to lock the screen before the laptop sleeps.

### `keyboardLight`
`offAfter` (60) — seconds without input until the keyboard light goes off. `0` = never.

### `rotation`
| Key | Default | Notes |
|---|---|---|
| `auto` | `true` | Follow the tilt sensor of a 2-in-1 |
| `output` | `""` | The screen to turn, as named by `hyprctl monitors`. Empty means the built-in one |

## Hyprland

What Aether asks of Hyprland is in a few small Lua files in
`~/.local/share/aether/hypr/`:

| File | What it does |
|---|---|
| `aether-binds.lua` | the keys, see [KEYBINDS.md](KEYBINDS.md) |
| `aether-rules.lua` | blur and animations of the panels |
| `aether-startup.lua` | starts the shell |
| `aether.lua` | loads the other three |

Your `hyprland.lua` loads them through the marked block at its top. Leave the block
there: Aether takes its keys first and then gives back every key that your config binds
further down.

To change one of the files, copy it to `~/.config/aether/hypr/`, run `hyprctl reload` once
and edit the copy. It is used instead of the original, and updates leave it alone. For
small things you do not need that. Your own config is read last, so what it says counts:

```lua
-- in your hyprland.lua: no blur behind the panels
hl.layer_rule({ match = { namespace = "aether-.*" }, blur = false })
```

## Resetting

Delete `~/.config/aether/config.json` and restart the shell — it regenerates
from defaults. Your themes and keyring entries are untouched.
