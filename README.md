<div align="center">

# ✦ Aether

**A fluid, secure, endlessly customizable desktop shell for Hyprland.**

Built with [Quickshell](https://quickshell.org) · Inspired by the best of
[Caelestia](https://github.com/caelestia-dots/shell) and [Ambxst](https://github.com/Axenide/Ambxst)

</div>

---

Aether is a complete desktop shell for [Hyprland](https://hyprland.org) on Arch Linux:
bar, launcher, notifications, control center, lock screen, wallpaper engine with
Material You dynamic theming, screen capture suite, clipboard manager, AI assistant —
all configurable live from a built-in graphical settings app, and all designed
security-first.

## Features

| | |
|---|---|
| **Bar** | Vertical (default) or horizontal, workspaces, active window, tray, status icons, clock |
| **Launcher** | Fuzzy app search, `:` emoji picker, `;` clipboard history, `>` actions |
| **Control center** | Wi-Fi, Bluetooth, audio mixer, brightness, night mode, game mode, power profiles, media, weather, system stats |
| **Notifications** | Popups + history, grouping, do-not-disturb, actions, inline reply |
| **Lock screen** | Real PAM authentication, fails closed, idle-lock via hypridle |
| **Theming** | Material You palette generated from your wallpaper (matugen), plus bundled presets (Catppuccin, Gruvbox, Nord, Tokyo Night, Rosé Pine) — hot-reloads everywhere |
| **Settings app** | Beautiful GUI editing every option live — no config file editing required (but you still can: it's all JSON) |
| **Capture suite** | Screenshot (region/window/screen), screen recording, color picker — with capture notifications so nothing records silently |
| **Clipboard** | cliphist-backed history with sensitive-data filtering (password manager entries are never stored) |
| **AI assistant** | Local-first via Ollama; optional Claude / OpenAI with keys stored in the system keyring, never in config files |
| **Weather** | Open-Meteo, no API key, no IP geolocation — you set your location explicitly |

## Security model (read this — it's the point)

- **The installer refuses to run as root** and uses `sudo` only for package installation. Read it before running it; that's why the install instructions below are two steps instead of `curl | sh`.
- **No telemetry. Zero network calls** unless you enable weather (Open-Meteo) or a cloud AI provider — both off by default.
- **Secrets live in the system keyring** (libsecret). Aether never writes API keys to disk in plain text.
- **The lock screen fails closed**: if PAM or the shell crashes while locked, the session stays locked (`ext-session-lock` protocol guarantees this at the compositor level).
- **Clipboard hygiene**: entries flagged by password managers (`x-kde-passwordManagerHint`) are never stored in history.
- **Every screen capture and recording fires a visible notification.**
- Config and state files are created `0600`/`0700`.

See [SECURITY.md](SECURITY.md) for the full threat model and how to report vulnerabilities.

## Installation (Arch Linux)

> **Aether is a shell, not an OS.** You need a working **Arch Linux** install and
> **Hyprland** that you can already launch. The installer offers to install Hyprland
> if it's missing and to enable the services features depend on (NetworkManager,
> Bluetooth, power-profiles-daemon), but it cannot install the base OS for you.

```sh
# 1. Download the installer and READ it. Never pipe scripts you haven't read into your shell.
curl -fsSL https://raw.githubusercontent.com/Lexiblub/aether/main/install.sh -o aether-install.sh
less aether-install.sh

# 2. Run it.
sh aether-install.sh
```

The installer will:

1. Verify it is **not** running as root and that you're on Arch (pacman).
2. Install dependencies from the official repos, and AUR packages (`quickshell-git`,
   `matugen-bin`, `ttf-material-symbols-variable-git`) via your AUR helper
   (paru/yay — it asks before building anything).
3. Clone Aether to `~/.local/share/aether` and link the shell into
   `~/.config/quickshell/aether`.
4. Install the `aether` CLI to `~/.local/bin`.
5. Write a default config to `~/.config/aether/` **only if none exists** (existing
   files are backed up, never overwritten).
6. Wire up Hyprland:
   - If you **already have** a `hyprland.conf`, it offers to add **one line** —
     `source = ~/.config/aether/hypr/aether.conf` — wrapped in markers so
     `aether uninstall` removes it cleanly. That's the entire footprint.
   - If you have **no** `hyprland.conf` (fresh Hyprland install), it offers to
     drop in a complete **starter config** that gives you a working session
     (sensible keybinds, a terminal on `Super+Q`, monitor/input defaults) and
     autostarts the shell. Edit it freely afterwards — it's yours.

Useful flags: `--dry-run` (show what would happen), `--no-aur` (skip AUR, print
manual instructions), `--ref <tag|commit>` (pin an exact version).

### Start it

```sh
aether          # start the shell (or restart Hyprland; exec-once is in aether.conf)
aether doctor   # check every dependency and permission
```

## CLI

```
aether                      start the shell
aether toggle <panel>       launcher | controlcenter | session | assistant | capture
aether lock                 lock the session
aether wallpaper <path|-r>  set wallpaper (-r = random from wallpapers dir) + regenerate colors
aether scheme <name|dynamic> switch theme preset or dynamic Material You
aether shot [region|window|screen]
aether record [start|stop|toggle]
aether pick                 color picker
aether settings             open the settings app
aether update               pull latest release and re-link
aether doctor               diagnose dependencies/permissions
aether uninstall            remove Aether (keeps your config unless --purge)
```

## Configuration

Everything lives in `~/.config/aether/config.json` and hot-reloads on save.
The settings app (`aether settings`) edits the same file. Full reference:
[docs/CONFIGURING.md](docs/CONFIGURING.md). Default keybinds:
[docs/KEYBINDS.md](docs/KEYBINDS.md).

## Default keybinds (Super = mod)

| Keys | Action |
|---|---|
| `Super + Space` | Launcher |
| `Super + C` | Control center |
| `Super + V` | Clipboard history (launcher `;` mode) |
| `Super + .` | Emoji picker (launcher `:` mode) |
| `Super + A` | AI assistant |
| `Super + Shift + S` | Screenshot region |
| `Super + Shift + R` | Record toggle |
| `Super + L` | Lock |
| `Super + Escape` | Power menu |
| `Super + ,` | Settings app |

## Requirements

Hyprland ≥ 0.45, Quickshell ≥ 0.2 (`quickshell-git` recommended), PipeWire,
NetworkManager, UPower. The installer handles all of it; `aether doctor` verifies it.

## Credits

- [Quickshell](https://quickshell.org) by outfoxxed — the framework that makes this possible
- [Caelestia](https://github.com/caelestia-dots/shell) — architectural inspiration: scheme engine, IPC design, fluid motion
- [Ambxst](https://github.com/Axenide/Ambxst) by Axenide — feature-set inspiration and the non-intrusive integration philosophy
- [matugen](https://github.com/InioX/matugen) — Material You palette generation

## License

MIT © Lexiblub
