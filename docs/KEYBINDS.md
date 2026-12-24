# Keybinds

Run `aether keys` to see every key as it is on your system right now.

If your own Hyprland config uses one of the keys below, **yours wins**. Aether's moves
to the same key with `Ctrl` added: if you use `Super + C`, the control center is on
`Ctrl + Super + C`.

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

## Special keys on your laptop

These also work on the lock screen, and an indicator shows what they did.

| Keys | Action |
|---|---|
| Volume up / down, mute, microphone mute | Sound |
| Play / pause, next, previous | Media player |
| Brightness up / down | Screen brightness, in small steps when it is dark |
| Keyboard light up / down, on / off | Keyboard light. Many laptops switch it by themselves; Aether shows the new level either way |
| Rotation lock | Automatic rotation on / off (some 2-in-1s have this button) |

## Inside a panel

`Esc` closes it.

**Launcher:** move with `↑` / `↓` or `Tab`, run with `Enter`. The first character you
type switches the mode:

| Prefix | Mode |
|---|---|
| *(none)* | Application search |
| `:` | Emoji picker |
| `;` | Clipboard history |
| `>` | Actions (lock, wallpaper, capture, DND, …) |

**Power menu:** move with `←` / `→` or `Tab`, choose with `Enter`. Log out, reboot and
shut down ask once more: press `Enter` again.

## Changing keys

You can bind anything of Aether's in your own `~/.config/hypr/hyprland.lua`:

```lua
hl.bind("SUPER + D", hl.dsp.global("aether:launcher"))            -- a panel or an action
hl.bind("Print", hl.dsp.exec_cmd("~/.local/bin/aether shot"))     -- an 'aether' command
```

`aether keys --names` lists the names that can follow `aether:`.

To change Aether's own keys instead, copy the file that defines them and edit your copy:

```sh
cp ~/.local/share/aether/hypr/aether-binds.lua ~/.config/aether/hypr/
```

Run `hyprctl reload` once. From then on, your copy is used instead of the original, and
Hyprland applies every change as soon as you save. Updates leave your copy alone. A line
in it looks like this. Change the keys on the left, or remove the line:

```lua
panel("SUPER + Space", "launcher", "Launcher")
run("SUPER + SHIFT + S", "shot region", "Screenshot of a region")
```
