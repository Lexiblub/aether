<div align="center">

# ✦ Aether

**A complete desktop for Hyprland, in one light program.**

[What it can do](#what-it-can-do) · [Try it](#try-it-first) · [Install](#installation-arch-linux) ·
[Keys](docs/KEYBINDS.md) · [Settings](docs/CONFIGURING.md) · [Extensions](docs/EXTENDING.md) · [Security](SECURITY.md)

</div>

![The desktop with the control center](docs/pictures/desktop.webp)

[Hyprland](https://hypr.land) arranges your windows. The rest of a desktop (a bar, a
launcher, quick settings, notifications, a calendar, screenshots, a lock screen, settings…)
is something you normally put together from a dozen programs with a dozen config files.
Aether is all of that in one program. It is made for laptops with Arch Linux, and has a
settings app for every option.

- **Light.** One program instead of many. A panel is only in memory once you open it, and
  nothing checks anything in the background that nobody looks at. It starts in less than a
  second, and while nothing happens, it needs next to no processor time
  ([the numbers](#how-light-it-is)).
- **Private.** It contacts nobody until you switch something on. Passwords and keys stay in
  the system's keyring. [SECURITY.md](SECURITY.md) lists every address that it can contact.
- **Yours.** Your Hyprland config stays as it is, and your own keys win. Change anything in
  the settings app, in one JSON file, or with an extension of your own.

## What it can do

| | |
|---|---|
| ![Launcher](docs/pictures/launcher.webp) | ![Calendar, to-do and notes](docs/pictures/dashboard.webp) |
| ![All workspaces](docs/pictures/overview.webp) | ![Drawing on a screenshot](docs/pictures/editor.webp) |
| ![Wallpapers](docs/pictures/wallpaper.webp) | ![Themes](docs/pictures/themes.webp) |
| ![Settings](docs/pictures/settings.webp) | ![Lock screen](docs/pictures/lock.webp) |

**Windows and workspaces**
- All workspaces at once with live pictures, and drag windows between them. `Alt + Tab` with previews
- Jump to any window with one letter. Steer the pointer with the keys
- A dock and a list of open windows for the bar. Put windows away and bring them back, show the
  desktop, open again what you closed last
- Save which apps are open and where, and get it all back with one key. Own workspaces for each screen
- Scratchpads, a drop-down terminal, tabs, six ways to arrange windows, a focus mode, hot corners
- A menu for each window: float, pin, see-through, pause its program, stay on top as a small window,
  or *always like this* for its app

**Launcher**
- Apps, files with a preview, open windows, settings, actions, web shortcuts, other computers, and
  programs to install or to remove
- A calculator for sums, units, currencies, dates, time zones and number systems
- Emoji, symbols, text faces, snippets, and everything that you copied, with pictures
- Understands `timer 10 min tea`, `remind me at 15:30 call Kim`, `event tomorrow 15:00 dentist`,
  `todo buy milk`, `shutdown in 45 min`, `qr https://example.org`, `password 24`
- All apps as large icons for a finger. A menu for your own scripts, like dmenu

**Control center**
- Wi-Fi (hidden, WPA3 and company networks, too, and a QR code for guests), Bluetooth with pairing,
  hotspot, airplane mode, and a VPN that switches itself on in networks that you do not trust
- Volume for each app, speakers and microphones, an equalizer, a microphone without noise,
  brightness also of other screens, night light
- USB drives, your phone, privacy (which app uses the microphone, camera or screen)
- Put the tiles and cards in the order that you want

**Time and notes**
- A calendar with your own appointments, calendars of other programs and links that you subscribe to.
  It reminds you, and one click joins the video meeting
- To-do list and notes as plain Markdown files, timers, alarms, a stopwatch, pomodoro, world clocks,
  the days until something
- Weather with air quality, pollen and a word before it rains, breaks for your eyes, and how long you use
  which app

**Notifications and music**
- Groups, buttons, replies, quiet hours, rules for each app, silence while you share your screen or
  watch something full screen
- Music with the words of the song, a mixer, a flash of the screen instead of a sound

**Screenshots and video**
- A part, a window, the screen, or a long page that scrolls. Draw, write, blur, number and crop, then
  copy, save or pin it to the screen
- Copy text out of a picture, read QR codes, pick a color, measure something, draw on the screen while
  you present
- Record video or GIFs, with what you hear and what you say. Save the last seconds afterwards
- Choose from pictures what others see when you share your screen, and light your face for a video call

**Laptop and 2-in-1**
- Saves power on battery, stops charging early to protect the battery, warns before it is empty,
  and shows its health and what it needs
- Locks, turns the screen off and sleeps when nobody is there. Lid, power button and docking as you want
- Second screen or projector with one key. Drag your screens into place, with a way back if the picture is gone
- Turns the screen, touch and pen with you. A keyboard on the screen (also to unlock), tablet mode,
  swipes from the edges, brightness like the light in the room
- Modes of your own, such as *Work* or *On the road*, change many things at once: by hand, at a time,
  in a Wi-Fi network, or while an app is open

**System**
- Password dialogs, a task manager, updates with Arch's news (pacman, AUR, Flatpak, firmware) and
  snapshots to go back to, clean-up, a warning before a disk fails or is full
- Default apps, autostart, web pages as apps, printers, firewall, SSH, fingerprint, name servers,
  language, time zone
- Save all settings in a file and take them to another laptop

**Look**
- 32 themes, or colors from your wallpaper. Light by day and dark at night
- Wallpapers from your folders, from the internet, as a video, or drawn by Aether in your colors.
  Slideshow, another one for each screen
- The same colors in GTK and Qt apps, terminals, btop, cava, Neovim, Helix and zathura
- Fonts, pointer, icons, gaps, borders, blur, six styles of animations. Clock, calendar, music and
  other widgets on the desktop, and icons if you want them
- A lock screen, and a matching login screen if you install it

**For everyone**
- Color filters for color blindness, a magnifier, larger text and pointer, mono sound, no animations,
  a flash when a notification comes, find the pointer, text read aloud, a switch for the screen reader

**And more**
- An AI assistant: local with Ollama, or Claude, OpenAI and compatible servers with your own key. Ask it
  about a text that you selected or a part of the screen
- 28 pages of settings with a search, and among them every option that Hyprland itself has
- Your own buttons for the bar (those for Waybar work), your own commands for the launcher and for
  when something happens

### Extensions

Not everybody needs these, so they are off at first, and then they cost nothing. Switch them on
in **Settings → Extensions**:

| | |
|---|---|
| Work | unread mails · notifications of GitHub and Forgejo · projects of VS Code, Zed and JetBrains · containers and virtual machines · system services · search inside files · convert files · dictate · translate · a dictionary · share by link |
| Your devices | Syncthing · Tailscale · an Android phone in a window · a tablet as a second screen · files to a phone with a QR code · Home Assistant · lights of the keyboard and the mouse · laptops with two graphics cards |
| Safety | encrypted backups · passwords from pass, Bitwarden or 1Password |
| Internet | download videos · news · bookmarks · prices of shares and currencies · speed test |
| Music and calm | internet radio · *What song is this?* · music waves · colors of the music · calm sounds |
| Fun | games from Steam, Lutris and Heroic · Wallpaper Engine · snow, leaves and fireflies · a cat that runs with the processor · a crosshair · a screensaver |
| And | prayer times · plugins of Hyprland |

[docs/EXTENDING.md](docs/EXTENDING.md) shows how to make one of your own.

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

> You need a working **Arch Linux** and **Hyprland 0.55 or newer**, with its config in the
> Lua format, `hyprland.lua`. The old `hyprland.conf` is no longer read since Hyprland 0.57
> ([how to move](https://hypr.land/news/26_lua/)). If you have no Hyprland or no config
> yet, the installer offers you both.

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
2. Install what is missing from Arch's own repositories.
3. Offer to start the services that features depend on: NetworkManager, Bluetooth and
   power-profiles-daemon. If something else manages your network (iwd,
   systemd-networkd, …), your power (TLP, tuned, auto-cpufreq, …) or your sound
   (PulseAudio), it leaves that alone and tells you what will not work.
4. Put Aether into `~/.local/share/aether`, link it into `~/.config/quickshell/aether`,
   and link the `aether` command into `~/.local/bin`.
5. Make a folder for your settings, `~/.config/aether`. If there is one, it stays as it is.
6. Wire up Hyprland:
   - If you **already have** a `hyprland.lua`, it offers to add **one small block** at
     its top, wrapped in markers so `aether uninstall` removes it cleanly. The rest of
     your config stays as it is, and your own keys win over Aether's.
   - If you have **none** (fresh Hyprland install), it offers a complete **starter
     config** that gives you a working session: a terminal on `Super + Q`, your keyboard
     layout, touchpad gestures. Edit it freely afterwards, it's yours.
7. Turn on the clipboard history, a small service of your user account.
8. Show the programs that Aether can do more with, and install those that you choose.

Files that are in the way are kept as a backup, never overwritten. You can run the
installer again at any time; it only does what is missing.

Useful flags: `--dry-run` (show what would happen), `--ref <tag|commit>` (pin an exact
version), `--yes` (don't ask), `--extras` (all programs from step 8).

### Start it

Aether starts with Hyprland. The installer offers to start it right away, too. A small
window then helps you with the first choices.

```sh
aether keys     # which key does what, and what your config changed about it
aether doctor   # check programs, settings, permissions, keys and hardware
aether extras   # other programs that Aether can do more with
```

### Keep it, or not

`aether update` shows what is new before it takes it. `aether uninstall` takes Aether out
again, together with everything that it added to the configs of other programs.

Your calendar, your to-do list and other files that you made are in
`~/.local/share/aether-data`, your settings in `~/.config/aether`. An update or an uninstall
does not touch them.

## The most important keys

| Keys | |
|---|---|
| `Super + Space` | launcher |
| `Super + C` | control center |
| `Super + D` | calendar, to-do, timers and notes |
| `Super + Tab` | all workspaces |
| `Super + X` | what to do with this window |
| `Super + V` | what you copied |
| `Super + Shift + S` | screenshot |
| `Super + Shift + W` | wallpaper and colors |
| `Super + P` | second screen |
| `Super + L` | lock |
| `Super + Escape` | power menu |
| `Super + ,` | settings |
| `Super + K` | all keys, as they are on your laptop |

If your own config already uses one of these keys, yours wins, and Aether's moves to the
same key with `Ctrl` added. Settings → Shortcuts changes any of them.
[docs/KEYBINDS.md](docs/KEYBINDS.md) has the whole list, with gestures.

## On a laptop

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
- When you fold it, tablet mode starts: the lock screen has a keyboard to touch, and swipes from
  the edges open launcher, control center, calendar and keyboard. Not every laptop tells Linux
  that it was folded. Then the **Tablet mode** tile does the same.

## In a terminal

`aether help` lists all commands, and the tab key completes them. Some of them:

```
aether do <action> [argument]   anything that Aether can do. 'aether actions' lists more than 130
aether get | set <option> …     read and change every setting
aether wallpaper <path> | -r    set a wallpaper, or a random one
aether scheme <name|dynamic>    a theme, or colors from the wallpaper
aether shot [region|window|screen|text|code|pin]
aether record [toggle|part]     record the screen
aether menu -p "Which one?"     let someone choose a line, for your scripts
aether webapp add <name> <address>          a web page as an app
aether backup | restore <file>  save all settings, and take them back
aether plugin add <git address> an extension by someone else
aether login-screen install     a login screen that looks like this
```

## How light it is

Measured on Arch Linux with Aether's default settings, 40 seconds after the start, in a virtual
laptop without a graphics card:

| | |
|---|---|
| Memory for Aether alone | 167 MB. An empty window made with Quickshell already takes 85 MB of that |
| With its share of the libraries that others use, too | 200 MB |
| Processor time while nothing happens | 0.15 % of one core |

And on the processor of a server, without a virtual machine in between:

| | |
|---|---|
| From the start to a finished desktop | 0.7 s |
| The launcher finds something among 250 apps | less than 0.1 s for each letter |
| A panel opens | 0.1 to 0.3 s the first time, then less than 0.1 s |
| 36 extensions switched on | 5 MB more memory, and no more processor time |

## Requirements

Hyprland 0.55 or newer with a `hyprland.lua`, Quickshell 0.3 or newer, PipeWire,
NetworkManager, UPower. The installer handles all of it; `aether doctor` verifies it.
[packaging/PKGBUILD](packaging/PKGBUILD) makes a package, if you prefer that.

## Credits

Aether is built with [Quickshell](https://quickshell.org) by outfoxxed, the framework that
makes this possible. All of its code is its own, but many ideas come from others who build
desktops for Hyprland:

- [Caelestia](https://github.com/caelestia-dots/shell) for the color schemes, the design of the
  commands and the fluid motion, and [Ambxst](https://github.com/Axenide/Ambxst) for much of the
  feature set and for staying out of your own config
- [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell),
  [dots-hyprland](https://github.com/end-4/dots-hyprland),
  [Noctalia](https://github.com/noctalia-dev/noctalia),
  [HyprPanel](https://github.com/Jas-SinghFSU/HyprPanel),
  [HyDE](https://github.com/HyDE-Project/HyDE),
  [Omarchy](https://github.com/basecamp/omarchy),
  [iNiR](https://github.com/snowarch/iNiR),
  [pyprland](https://github.com/hyprland-community/pyprland) and
  [Vicinae](https://github.com/vicinaehq/vicinae) for showing what people want from a desktop

And the programs that do the hard work behind some features:
[matugen](https://github.com/InioX/matugen) (colors from a wallpaper),
[cliphist](https://github.com/sentriz/cliphist) (clipboard),
[Tesseract](https://github.com/tesseract-ocr/tesseract) (text in pictures),
[whisper.cpp](https://github.com/ggml-org/whisper.cpp) (dictation),
[SongRec](https://github.com/marin-m/SongRec) (names of songs),
[restic](https://github.com/restic/restic) (backups),
[yt-dlp](https://github.com/yt-dlp/yt-dlp) (videos),
[wayvnc](https://github.com/any1/wayvnc) (a tablet as a screen) and
[scrcpy](https://github.com/Genymobile/scrcpy) (a phone in a window).

## License

MIT © Lexiblub
