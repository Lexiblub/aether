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
security-first. It is at home on a laptop: battery, sleep, keyboard light and screen
rotation are taken care of.

## Features

| | |
|---|---|
| **Bar** | Vertical (default) or horizontal, workspaces, active window, tray, status icons, battery percentage, clock |
| **Launcher** | Fuzzy app search, `:` emoji picker, `;` clipboard history, `>` actions |
| **Control center** | Wi-Fi, Bluetooth, volume, screen and keyboard brightness, battery, power profiles, keep awake, auto-rotate, game mode, media, weather, system stats |
| **Laptop** | Saves power on battery, locks and sleeps when nobody is there, warns when the battery runs low, turns the keyboard light off when it is not needed, rotates screen and touch on a 2-in-1 |
| **Notifications** | Popups + history, do-not-disturb, actions |
| **Lock screen** | Real PAM authentication, fails closed, locks when idle and before sleep |
| **Theming** | Material You palette generated from your wallpaper (matugen), plus bundled presets (Catppuccin, Gruvbox, Nord, Tokyo Night, Rosé Pine) — hot-reloads everywhere |
| **Settings app** | Beautiful GUI editing every option live — no config file editing required (but you still can: it's all JSON) |
| **Capture suite** | Screenshot (region/window/screen), screen recording, color picker — with capture notifications so nothing records silently |
| **Clipboard** | cliphist-backed history with sensitive-data filtering (password manager entries are never stored) |
| **AI assistant** | Local-first via Ollama; optional Claude / OpenAI with keys stored in the system keyring, never in config files |
| **Weather** | Open-Meteo, no API key, no IP geolocation — you set your location explicitly |

## Security model (read this — it's the point)

- **The installer refuses to run as root** and uses `sudo` only to install packages and to start the system services they bring. Read it before running it; that's why the install instructions below are two steps instead of `curl | sh`.
- **No telemetry. Zero network calls** unless you enable weather (Open-Meteo) or a cloud AI provider — both off by default. The one exception is the album cover, if your music player gives a web address for it.
- **Secrets live in the system keyring** (libsecret). Aether never writes API keys to disk in plain text.
- **The lock screen fails closed**: if PAM or the shell crashes while locked, the session stays locked (`ext-session-lock` protocol guarantees this at the compositor level). The shell then restarts and shows the lock screen again.
- **Clipboard hygiene**: entries flagged by password managers (`x-kde-passwordManagerHint`) are never stored in history.
- **Every screen capture and recording fires a visible notification.**
- Config and state live in folders that only you can open (`0700`).

See [SECURITY.md](SECURITY.md) for the full threat model and how to report vulnerabilities.

## Try it first

You can look at Aether in a virtual laptop, in a window of its own. Nothing else on your
computer changes:

```sh
sudo pacman -S --needed qemu-desktop
git clone https://github.com/Lexiblub/aether
bash aether/try-in-vm.sh
```

The first time, it downloads Arch's official image and installs Hyprland and Aether in it,
which takes a few minutes. After that, the same command opens it within seconds. If it
gets stuck, close the window and run it again. `--remove` deletes it.

## Installation (Arch Linux)

> **Aether is a shell, not an OS.** You need a working **Arch Linux** install and
> **Hyprland 0.55 or newer**, with its config in the Lua format, `hyprland.lua`.
> The old `hyprland.conf` is no longer read since Hyprland 0.57
> ([how to move](https://hypr.land/news/26_lua/)). If you have no Hyprland or no
> config yet, the installer offers you both.

```sh
# 1. Download the installer and READ it. Never pipe scripts you haven't read into your shell.
curl -fsSL https://raw.githubusercontent.com/Lexiblub/aether/main/install.sh -o aether-install.sh
less aether-install.sh

# 2. Run it.
bash aether-install.sh
```

Or clone the repository and run `bash install.sh` in it. That installs the files as
they are in your clone.

The installer will:

1. Verify it is **not** running as root and that you're on Arch (pacman).
2. Install what is missing from Arch's own repositories. Nothing comes from the AUR.
3. Offer to start the services that features depend on: NetworkManager, Bluetooth and
   power-profiles-daemon. If something else manages your network (iwd,
   systemd-networkd, …), your power (TLP, tuned, auto-cpufreq, …) or your sound
   (PulseAudio), it leaves that alone and tells you what will not work.
4. Put Aether into `~/.local/share/aether`, link it into `~/.config/quickshell/aether`,
   and link the `aether` command into `~/.local/bin`.
5. Write a default config to `~/.config/aether/` **only if none exists**.
6. Wire up Hyprland:
   - If you **already have** a `hyprland.lua`, it offers to add **one small block** at
     its top, wrapped in markers so `aether uninstall` removes it cleanly. The rest of
     your config stays as it is, and your own keys win over Aether's.
   - If you have **none** (fresh Hyprland install), it offers a complete **starter
     config** that gives you a working session: a terminal on `Super+Q`, your keyboard
     layout, touchpad gestures. Edit it freely afterwards — it's yours.
7. Turn on the clipboard history, a small service of your user account.

Files that are in the way are kept as a backup, never overwritten. You can run the
installer again at any time; it only does what is missing.

Useful flags: `--dry-run` (show what would happen), `--ref <tag|commit>` (pin an exact
version), `--yes` (don't ask).

### Start it

Aether starts with Hyprland. The installer offers to start it right away, too.

```sh
aether keys     # which key does what, and what your config changed about it
aether doctor   # check programs, permissions, keys and hardware
```

## CLI

```
aether                          start the shell in this terminal
aether daemon                   start it in the background
aether restart | quit | log     restart or stop it, or show its messages
aether toggle <panel>           launcher | controlcenter | session | assistant | capture | settings
aether lock                     lock the session
aether wallpaper <path> | -r    set wallpaper (-r = random from wallpapers dir) + regenerate colors
aether scheme <name|dynamic>    switch theme preset or dynamic Material You
aether shot [region|window|screen]
aether record [toggle|start|stop]
aether pick                     color picker
aether brightness up|down|<percent>
aether light up|down|toggle|<percent>       keyboard light
aether rotate auto|normal|left-up|right-up|bottom-up
aether settings                 open the settings app
aether keys                     which key does what
aether doctor                   diagnose dependencies, permissions and hardware
aether update                   update to the latest version (shows what changed first)
aether uninstall [--purge]      remove Aether (keeps your config unless --purge)
```

## Configuration

Everything lives in `~/.config/aether/config.json` and hot-reloads on save.
The settings app (`aether settings`) edits the same file. Full reference:
[docs/CONFIGURING.md](docs/CONFIGURING.md). Default keybinds:
[docs/KEYBINDS.md](docs/KEYBINDS.md).

## Laptops

What Aether does by default. All of it is in **Settings → Power**.

| | On battery | Plugged in |
|---|---|---|
| Power profile | power saver | the one you had before |
| Lock the screen | after 5 minutes | after 5 minutes |
| Screen off | after 6 minutes | after 6 minutes |
| Sleep | after 10 minutes | after 30 minutes |

- A video keeps the screen on. Music lets it turn off, but keeps the laptop awake. The
  **Keep awake** tile in the control center stops all of it for a while.
- The screen locks before the laptop sleeps, also when you close the lid.
- If you already run hypridle with settings of your own, those stay in charge and
  Aether does none of this.
- The keyboard light goes off after a minute without any input and comes back when you
  touch the laptop again. If yours has no such light, you will not see anything about it.
- A 2-in-1 turns its screen, touch and pen with you. **Auto-rotate** in the control
  center holds the current position, and `aether rotate left-up` turns it by hand.
- There is no on-screen keyboard yet, so unlocking needs a real one.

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

If your own config already uses one of these keys, yours wins, and Aether's moves to the
same key with `Ctrl` added. `aether keys` shows where everything ended up.

## Requirements

Hyprland ≥ 0.55 with a `hyprland.lua`, Quickshell ≥ 0.3, PipeWire, NetworkManager,
UPower. The installer handles all of it; `aether doctor` verifies it.

## Credits

- [Quickshell](https://quickshell.org) by outfoxxed — the framework that makes this possible
- [Caelestia](https://github.com/caelestia-dots/shell) — architectural inspiration: scheme engine, IPC design, fluid motion
- [Ambxst](https://github.com/Axenide/Ambxst) by Axenide — feature-set inspiration and the non-intrusive integration philosophy
- [matugen](https://github.com/InioX/matugen) — Material You palette generation

## License

MIT © Lexiblub
