# Keybinds

These are defined in `~/.config/aether/hypr/binds.conf` and are yours to edit.
`Super` is the default modifier (`$mainMod` in Hyprland terms).

## Panels & actions

| Keys | Action |
|---|---|
| `Super + Space` | Open the launcher |
| `Super + C` | Toggle the control center |
| `Super + V` | Clipboard history (launcher `;` mode) |
| `Super + .` | Emoji picker (launcher `:` mode) |
| `Super + A` | AI assistant |
| `Super + ,` | Settings app |
| `Super + Escape` | Power / session menu |
| `Super + L` | Lock the session |
| `Super + N` | Toggle do-not-disturb |

## Capture

| Keys | Action |
|---|---|
| `Super + Shift + S` | Screenshot a region |
| `Super + Shift + Alt + S` | Screenshot the whole screen |
| `Super + Shift + R` | Start / stop screen recording |
| `Super + Shift + C` | Color picker |

## Launcher prefixes

Once the launcher is open, the first character switches mode:

| Prefix | Mode |
|---|---|
| *(none)* | Application search |
| `:` | Emoji picker |
| `;` | Clipboard history |
| `>` | Actions (lock, wallpaper, capture, DND, …) |

Navigate with `↑`/`↓` (or `Tab`), run with `Enter`, dismiss with `Esc`.

## Media & hardware keys

Volume, brightness, and play/pause/next/previous keys are bound to the matching
`XF86Audio*` / `XF86MonBrightness*` keys and route through Aether so the OSD
appears. Edit the `bindle`/`bindl` lines in `binds.conf` to change them.

## Rebinding

Every line in `binds.conf` is standard Hyprland syntax. The panel toggles use
Hyprland's global-shortcut protocol:

```
bind = SUPER, Space, global, aether:launcher
```

The part after `aether:` is the shortcut name (see `modules/shortcuts/Shortcuts.qml`
for the full list). The capture binds just call the CLI:

```
bind = SUPER SHIFT, S, exec, $HOME/.local/bin/aether shot region
```

Change the key combo on the left; keep the action on the right. Reload Hyprland
(`hyprctl reload`) to apply.
