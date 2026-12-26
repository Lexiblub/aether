# Configuring Aether

You can change everything in the settings app: `Super + ,` or `aether settings`. Type in
its search field to find an option. This page is for those who like files.

| File in `~/.config/aether/` | What is in it |
|---|---|
| `config.json` | everything about the shell. This page explains it |
| `hyprland.json` | what the settings app changed about [Hyprland](#hyprland) |
| `themes/` | [your own themes](#your-own-themes) |
| `commands/` | [your own commands](EXTENDING.md#commands-in-the-launcher) for the launcher |
| `plugins/` | [your own extensions](EXTENDING.md#extensions) |
| `hypr/` | your copies of Aether's Hyprland files |

`config.json` holds only the options that are different from the defaults, so you see at once
what you changed. The shell reads it again as soon as you save it, without a restart. An option
that you take out of the file goes back to its default. For scripts and keys, or to look
something up:

```sh
aether get                        # every option, and what it is set to
aether get bar                    # those of the bar
aether get bar.position           # left
aether set bar.position top
aether set bar.showClock toggle   # on or off
aether reset bar.position         # back to the default
```

The tab key completes all of this in bash and fish. For zsh, put this into your `.zshrc`, above
`compinit`: `fpath+=(~/.local/share/aether/completions)`

Your calendar, your to-do list, the pictures of web apps and the speech model for dictation are
in `~/.local/share/aether-data`. What Aether remembers, such as the wallpaper, is in
`~/.local/state/aether`.

```sh
aether backup             # your settings, calendar and to-do list in one file
aether restore <file>     # and back again, also on another laptop
```

Some options need a program that is not there after the installation. `aether extras` shows
them all, and installs the ones that you choose.

## Looks

### `appearance`

| Key | Default | Notes |
|---|---|---|
| `scheme` | `"catppuccin-mocha"` | the name of a theme, `"dynamic"` for the colors of your wallpaper, or `"color"` for one color of your choice |
| `color` | `"#8b7cf6"` | for the scheme `"color"` |
| `style` | `"tonal-spot"` | how colors are made from a picture or a color: `tonal-spot`, `neutral`, `vibrant`, `expressive`, `rainbow`, `fruit-salad`, `fidelity`, `content`, `monochrome` |
| `contrast` | `0` | `-1` (soft) to `1` (strong) |
| `darkMode` | `true` | dark or light |
| `dayNight` | `"off"` | light by day and dark at night: `off`, `sun` (sunrise and sunset) or `times` |
| `dayFrom`, `nightFrom` | `"07:00"`, `"20:00"` | for `times` |
| `partner` | `""` | the theme for the other half of the day. Empty: the one that belongs to it |
| `rounding`, `spacing`, `fontScale` | `1.0` | larger or smaller corners, gaps and letters |
| `animationSpeed` | `1.0` | `0` switches all animations off |
| `panelOpacity` | `0.9` | how solid the panels are. With `1`, nothing shines through |
| `screenCorners` | `0` | round corners of the screen, in pixels |
| `fontFamily` | `"Inter"` | |
| `monoFontFamily` | `"JetBrainsMono Nerd Font"` | for code and numbers |
| `iconTheme`, `cursorTheme` | `""` | empty: the one of the system |
| `cursorSize` | `24` | |
| `apps` | `[]` | programs that get the colors, too, see [below](#colors-for-other-programs) |
| `templates` | `[]` | your own files with colors in them, see [below](#colors-for-other-programs) |

Themes that come with it: `ayu-dark`, `ayu-light`, `ayu-mirage`, `black`,
`catppuccin-frappe`, `catppuccin-latte`, `catppuccin-macchiato`, `catppuccin-mocha`,
`dracula`, `everforest-dark`, `everforest-light`, `flexoki-dark`, `flexoki-light`,
`gruvbox-dark`, `gruvbox-light`, `kanagawa`, `kanagawa-dragon`, `kanagawa-lotus`, `nord`,
`nord-light`, `one-dark`, `one-light`, `oxocarbon`, `paper`, `rose-pine`,
`rose-pine-dawn`, `rose-pine-moon`, `solarized-dark`, `solarized-light`, `tokyonight`,
`tokyonight-day`, `tokyonight-storm`.

#### Your own themes

Copy one that you like into `~/.config/aether/themes/` and change it there:

```sh
mkdir -p ~/.config/aether/themes
cp ~/.local/share/aether/themes/nord.json ~/.config/aether/themes/mine.json
```

`name` has to be the name of the file, `label` is what the settings app shows, `flavor` is
`dark` or `light`, and `pair` names the theme for the other half of the day. `terminal` is
the list of the 16 colors for terminals. You can leave it out.

#### Colors for other programs

`apps` is a list of: `hyprland` (borders of windows), `gtk`, `qt`, `terminals` (kitty, foot,
Alacritty and Ghostty), `btop`, `cava`, `neovim`, `helix`, `zathura` and `pywal` (for
programs that read pywal's files, such as Pywalfox). Each of them means a line in the
config of that program, which loads the colors. Aether keeps a copy of your file beside
it, with the ending `.before-aether`, and takes the line out again when you switch it off.

For everything else there are templates: a file of yours in which Aether replaces the
names of colors.

```json
"templates": [
    { "from": "~/.config/dunst/colors.template", "to": "~/.config/dunst/colors", "run": "pkill dunst" }
]
```

`{{primary}}` becomes `#88c0d0`, `{{primary:x}}` becomes `88c0d0` and `{{primary:rgb}}`
becomes `136,192,208`. The names are those in a theme file, and also `color0` to `color15`,
`mode` (`dark` or `light`) and `wallpaper`.

### `wallpaper`

| Key | Default | Notes |
|---|---|---|
| `directory` | `"~/Pictures/Wallpapers"` | pictures and videos |
| `fit` | `"crop"` | `crop`, `fit`, `stretch`, `center` or `tile` |
| `change` | `"grow"` | how a new one appears: `grow`, `fade`, `wipe`, `slide` or `none` |
| `every` | `0` | minutes until the next one, `0` = never |
| `random` | `true` | or one after the other |
| `dim` | `0` | makes it darker, up to `0.8` |
| `night` | `""` | another picture at night |
| `videoOnBattery` | `false` | otherwise a video stands still while unplugged |
| `online` | `false` | **asks the internet:** look for pictures on Wallhaven and Bing |
| `daily` | `false` | **asks the internet:** Bing's picture of the day |

Instead of a file you can name one that Aether draws itself in the colors of the theme:
`aether wallpaper aether:hills`, or `waves`, `circles`, `glow` and `plain`.

### `desktop`

`icons` (`false`) shows the files of `~/Desktop`. `widgets` is the list of things on the
desktop. It is easier to put them there with the mouse (`aether do widgets`). In the file,
one of them looks like this. `x` and `y` are parts of the screen:

```json
{ "type": "clock", "style": "analog", "x": 0.5, "y": 0.3, "size": 1.2, "card": false, "screen": "eDP-1" }
```

Types: `clock` (styles: none, `stacked`, `analog`), `month`, `agenda`, `weather`, `todo`,
`note`, `media`, `system`, `picture` (with `path`), `command` (with `command`), and
`plugin:<name>` for those of [extensions](EXTENDING.md#extensions).

### `nightLight` and `filters`

| Key | Default | Notes |
|---|---|---|
| `nightLight.when` | `"off"` | `off`, `always`, `sun` or `times` (from `appearance.nightFrom` to `dayFrom`) |
| `nightLight.temperature` | `4200` | Kelvin. `6500` changes nothing |
| `filters.gray` | `0` | takes the colors away, `0` to `1` |
| `filters.invert` | `false` | |
| `filters.blind` | `""` | for color blindness: `protan`, `deutan` or `tritan` |
| `filters.soft` | `0` | makes white less bright, `0` to `1` |

## Bar, launcher and panels

### `bar`

| Key | Default | Notes |
|---|---|---|
| `position` | `"left"` | `left`, `right`, `top` or `bottom` |
| `floating` | `false` | with a gap around it |
| `islands` | `false` | three separate pieces instead of one |
| `hide` | `"never"` | `always`: until the pointer touches the edge |
| `size` | `44` | pixels |
| `screens` | `[]` | only on these, for example `["eDP-1"]`. Empty: on every screen |
| `start`, `center`, `end` | | what is where, see below |
| `buttons` | `[]` | [your own buttons](EXTENDING.md#buttons-in-the-bar) |
| `workspaceStyle` | `"dots"` | `dots`, `numbers` or `icons` (of the apps in it) |
| `workspaceCount` | `5` | how many it shows at least |
| `clock24h` | `true` | |
| `showDate` | `false` | next to the clock |
| `showBattery` | `true` | percent next to the battery |
| `showWorkspaces`, `showActiveWindow`, `showMedia`, `showTray`, `showStatusIcons`, `showClock` | `true` | `false` hides that piece without taking it out of the lists |

The pieces for `start`, `center` and `end`:

| | |
|---|---|
| `launcher` | a button that opens the launcher |
| `workspaces` | |
| `window` | the title of the current window. Right-click for its menu |
| `taskbar` | an icon for each window of this workspace |
| `layout` | how this workspace arranges its windows. Click for the next way |
| `submap` | the name of a set of keys (a submap of Hyprland) while it is in use. Click to leave it |
| `media` | what plays |
| `tray` | icons of apps that run in the background |
| `privacy` | while something uses the microphone, the camera or your screen |
| `recording` | while you record. Click to stop |
| `timers` | while one is running |
| `drives` | while a USB drive is plugged in. Right-click ejects it |
| `updates` | while there are some |
| `weather` | |
| `stats` | processor and memory. Measures all the time, so it costs a little battery |
| `touch` | the on-screen keyboard, in tablet mode |
| `keyboard` | the keyboard layout, if you have more than one |
| `status` | network, Bluetooth, sound and battery |
| `bell` | how many notifications wait |
| `clock`, `power`, `space` | |
| `own:<name>` | your own button of that name |
| `plugin:<name>` | from an extension |

### `controlcenter`

`tiles` is the list of tiles: `wifi`, `bluetooth`, `dnd`, `keepAwake`, `nightLight`,
`darkMode`, `autoRotate`, `gameMode`, `focusMode`, `vpn`, `hotspot`, `airplane`, `phone`,
`chargeLimit`, `keyboard`, `tabletMode`, `touchpad`, `autoBrightness`, `mic`, `record`.
A tile that your laptop has no use for stays away. `cards` are the parts below them:
`sliders`, `battery`, `media`, `weather`, `stats`, `notifications`. The pencil in the control
center changes both.

### `launcher`

| Key | Default | Notes |
|---|---|---|
| `maxResults` | `8` | |
| `width` | `560` | pixels |
| `showActions` | `true` | actions among the results, not only after `>` |
| `showModes` | `true` | the row of modes below the search field |
| `preview` | `true` | what is in a file, beside the list, while you search for files (`/`) or in what you copied (`;`) |
| `insert` | `true` | emoji, snippets and old copies go right into the window. Otherwise they are only copied |
| `searchUrl` | `"https://duckduckgo.com/?q="` | what "search the web" opens |
| `superKey` | `false` | the `Super` key alone opens the launcher |
| `snippets` | `[]` | texts to insert: `{ "name": "Address", "text": "…" }`. `{date}` and `{time}` in them are filled in |
| `currency` | `false` | **asks the internet:** exchange rates from frankfurter.dev, once a day |

### `apps`

| Key | Default | Notes |
|---|---|---|
| `pinned` | `[]` | first in the launcher, and in the dock |
| `hidden` | `[]` | not in the launcher at all |
| `fast` | `[]` | always start with the fast graphics card, on laptops with two |
| `terminal` | `""` | empty: the first one found |
| `restore` | `false` | opens the apps of last time after the login, on their workspaces |
| `autostart` | `false` | starts the programs in `~/.config/autostart`, as other desktops do |

Apps are written as in their desktop files, for example `"org.mozilla.firefox"`.

### `windows`, `dock` and `corners`

| Key | Default | Notes |
|---|---|---|
| `windows.switcherPictures` | `true` | `Alt + Tab` shows what is in the windows |
| `windows.overviewLive` | `false` | moving pictures in the overview. Costs battery |
| `windows.dropdownHeight` | `0.5` | of the terminal that drops down, a part of the screen |
| `windows.scratchpads` | `[]` | apps that hide until you call them: `{ "name": "music", "command": "spotify" }`. Call it with `aether do scratchpad music` |
| `windows.lidOff` | `true` | the laptop's own screen goes off when the lid closes and there is another one |
| `windows.ownWorkspaces` | `false` | each screen has workspaces 1 to 10 of its own. The laptop's own screen is the first one. `Super + 1` to `0` go there, with Shift they take the window along. For other keys: `hl.bind("ALT + 1", function() require("aether-tools").go(1) end)`, or `take(1)` for the window |
| `windows.smartGaps` | `false` | no gaps, border and round corners around a window that is alone |
| `windows.arrangements` | `[]` | apps that open together, each in its place. Save them in Settings → Windows, or with `aether do saveArrangement Work`. Open them with `aether do arrangements Work` |
| `dock.enabled` | `false` | |
| `dock.position` | `"bottom"` | `bottom`, `left`, `right` or `top` |
| `dock.hide` | `"windows"` | `never`, `windows` (when there are some) or `always` |
| `dock.iconSize` | `46` | pixels |
| `dock.launcher` | `true` | a button for all apps |
| `dock.badges` | `true` | unread notifications |
| `corners.topLeft`, `topRight`, `bottomLeft`, `bottomRight` | `""` | an [action](EXTENDING.md#actions) for each corner of the screen |

### `notifs` and `osd`

| Key | Default | Notes |
|---|---|---|
| `notifs.popupTimeout` | `5000` | milliseconds |
| `notifs.maxVisible` | `4` | |
| `notifs.position` | `"top-right"` | `top-left`, `top`, `top-right`, `bottom-left`, `bottom` or `bottom-right` |
| `notifs.actionOnClick` | `true` | a click opens what it is about |
| `notifs.group` | `true` | by app, in the control center |
| `notifs.past` | `30` | how many are remembered after they are gone, until you log out |
| `notifs.sound` | `""` | `"default"`, or a sound file. Empty: silent |
| `notifs.flash` | `false` | the edge of the screen lights up |
| `notifs.quietHours` | `false` | do not disturb from `quietFrom` (`"22:00"`) to `quietTo` (`"07:00"`) |
| `notifs.quietWhileSharing` | `true` | no popups while others see your screen |
| `notifs.quietInFullscreen` | `false` | |
| `notifs.rules` | `[]` | for single apps: `{ "app": "Spotify", "show": "quiet" }`, or `"never"`, and `"sound": false` |
| `osd.timeout` | `1500` | milliseconds, for the display of volume and brightness |
| `osd.capsLock` | `true` | says so when Caps Lock goes on or off |
| `osd.workspace` | `false` | the number of the workspace, when you change it |

## Sound, music and time

| Key | Default | Notes |
|---|---|---|
| `sound.step` | `5` | percent, for the volume keys |
| `sound.boost` | `false` | up to 150 % |
| `sound.equalizer` | `false` | changes how everything sounds |
| `sound.bands` | `[]` | its ten levels, from 31 Hz to 16 kHz. Each from `-12` to `12` |
| `sound.headphones` | `""` | instead of the levels: a profile for your headphones, a `… ParametricEQ.txt` of [AutoEq](https://github.com/jaakkopasanen/AutoEq) |
| `sound.cleanMicrophone` | `false` | takes out the noise around you. Needs `noise-suppression-for-voice` |
| `sound.pushToTalk` | `false` | the microphone is off, except while you hold the key for the [action](EXTENDING.md#actions) `talk` |
| `media.lyrics` | `false` | **asks the internet:** the words of a song, from lrclib.net |
| `time.sound` | `"alarm"` | for timers and alarms. A sound file, or empty for silence |
| `time.snooze` | `5` | minutes |
| `time.work`, `rest`, `longRest` | `25`, `5`, `15` | the Pomodoro timer, in minutes |
| `time.pomodoroQuiet` | `true` | do not disturb while you focus |
| `time.places` | `[]` | world clocks, for example `["Asia/Tokyo"]` |
| `time.breakEvery` | `0` | minutes until you should look away from the screen, `0` = never |
| `time.screenTime` | `false` | counts how long you use which app. It stays on this laptop |
| `agenda.remind` | `10` | minutes before an appointment, `0` = never. If a link for Zoom, Meet, Teams, Jitsi or the like is in it, the reminder has a button to join |
| `agenda.folders` | | where calendar files (`.ics`) are, for example from vdirsyncer |
| `agenda.links` | `[]` | **asks the internet:** calendars at an address: `{ "name": "Work", "url": "https://….ics" }` |
| `agenda.weekStart` | `1` | `0` = Sunday, `1` = Monday, `6` = Saturday |
| `agenda.weekNumbers` | `false` | |
| `todo.file` | `"~/.local/share/aether-data/todo.md"` | a list in Markdown, `- [ ] Milk` |
| `notes.folder` | `"~/Documents/Notes"` | one Markdown file for each note |

### `weather`

**Asks the internet**, api.open-meteo.com, once you switch it on. Search for your town in
Settings → Weather. There is no guessing of the place from your internet address.

| Key | Default | Notes |
|---|---|---|
| `enabled` | `false` | |
| `locationName`, `latitude`, `longitude` | `""` | |
| `fahrenheit` | `false` | |
| `air` | `true` | the quality of the air, pollen (only in Europe) and how strong the sun is |
| `warn` | `false` | a notification when rain is coming within two hours |

### `ai`

| Key | Default | Notes |
|---|---|---|
| `enabled` | `false` | |
| `provider` | `"ollama"` | `ollama` (on this laptop), `anthropic` or `openai` (**both ask the internet**) |
| `ollamaUrl` | `"http://127.0.0.1:11434"` | |
| `ollamaModel` | `"llama3.2"` | |
| `anthropicModel` | `"claude-opus-4-8"` | |
| `openaiUrl` | `"https://api.openai.com/v1"` | or any server that speaks like it, such as LM Studio, llama.cpp, vLLM, OpenRouter |
| `openaiModel` | `"gpt-4o-mini"` | |
| `systemPrompt` | … | goes before every conversation |
| `questions` | `[]` | your own questions about selected text: `{ "name": "Formal", "ask": "Write this in a formal way." }` |

The keys for the last two are **not** stored here, but in the keyring of the system. Add them
in Settings → AI, or with `scripts/secret.sh set anthropic`, which reads the key from its
input.

In the panel of the assistant, a text that you selected or a part of the screen can be what the
question is about: `aether do askSelection`, `aether do askScreen`. A model has to understand
pictures for the second one. With Ollama that is `llama3.2-vision`, for example.

### `speech`

`aether do readAloud` reads the text that you selected, with `espeak-ng`. If `piper-tts` and one
of its voices are installed, they are used instead, and sound like a person. Voices can also lie
in `~/.local/share/aether-data/voices`.

| Key | Default | Notes |
|---|---|---|
| `speed` | `175` | words in a minute |
| `language` | `""` | such as `"de"` |
| `command` | `""` | another program that gets the text as its input |

## Capture and clipboard

| Key | Default | Notes |
|---|---|---|
| `capture.folder` | `"~/Pictures/Screenshots"` | |
| `capture.videos` | `"~/Videos/Recordings"` | |
| `capture.copy` | `true` | copy a screenshot as well |
| `capture.edit` | `false` | open the editor right away |
| `capture.pointer` | `false` | show the pointer on screenshots |
| `capture.languages` | `""` | for reading text, such as `"eng+deu"`. Empty: all that are installed |
| `capture.colorFormat` | `"hex"` | of the color picker: `hex`, `bare` (without `#`), `rgb` or `hsl` |
| `capture.sound` | `false` | record what you hear |
| `capture.microphone` | `false` | |
| `capture.gif` | `false` | record a GIF instead of a video |
| `capture.frames` | `30` | per second |
| `capture.lightWithCamera` | `false` | a bright frame around the screen lights up your face while the camera is in use |
| `capture.lightWarmth` | `4500` | kelvin, from `3000` (like a lamp) to `6500` (like the sky) |
| `capture.lightWidth` | `120` | |
| `capture.replay` | `0` | keep the last seconds all the time, to save them afterwards. Needs `gpu-screen-recorder` |
| `clipboard.maxItems` | `200` | [cliphist](https://github.com/sentriz/cliphist) keeps the history. What password managers copy is never in it |

## Locking, power and the hardware of a laptop

### `lock`, `session` and `security`

| Key | Default | Notes |
|---|---|---|
| `lock.showClock`, `blurWallpaper` | `true` | |
| `lock.media` | `true` | what plays, with its buttons |
| `lock.status` | `true` | battery, network and how many notifications wait |
| `lock.power` | `true` | buttons for sleep, restart and shut down |
| `lock.leash` | `""` | the address of a Bluetooth device, such as your phone. Locks the screen when it goes away |
| `lock.fingerprint` | `false` | next to the password. Needs `fprintd` |
| `session.confirmActions` | `true` | shut down and the like need a second click |
| `session.logoutCommand` | `""` | what "Log out" runs. Empty: leave Hyprland. If you start Hyprland with uwsm, set `"uwsm stop"` |
| `security.lockBeforeSuspend` | `true` | however the sleep starts: the menu, the lid, or because nobody is there |
| `security.passwordDialog` | `true` | ask for your password when a program needs more rights. If another program does that already, Aether leaves it to that one |

Settings → Security also has switches for the firewall and for logging in from other computers with
SSH. They change the system, not this file.

### `power`

A time of `0` means never.

| Key | Default | Notes |
|---|---|---|
| `saverOnBattery` | `true` | the power-saver profile while unplugged, and back to the one you had when plugged in |
| `fewerEffects` | `false` | no blur and no shadows while unplugged |
| `lowBatteryWarnings` | `true` | at 20 %, 10 % and 5 % |
| `lockAfter` | `5` | minutes without input |
| `screenOffAfter` | `6` | minutes. On the lock screen it is always one minute |
| `sleepAfterOnBattery` | `10` | minutes |
| `sleepAfterPluggedIn` | `30` | minutes |
| `autoBrightness` | `false` | as bright as the room, with a light sensor. It learns from what you change |
| `button` | `"menu"` | the power button: `menu`, `sleep` or `system` (what systemd is set to) |

A program that asks to keep the screen on, such as a video player, puts all of this on
hold, and so does **Keep awake** in the control center. While music plays, the laptop
does not sleep, but the screen still turns off and locks.

**If you run a hypridle of your own, it stays in charge.** Aether notices it a few
seconds after login, and the four times then do nothing. To use them, remove hypridle from
your autostart and log in again. You do not have to start hypridle yourself: Aether runs it
to lock the screen before the laptop sleeps.

### Input and 2-in-1

| Key | Default | Notes |
|---|---|---|
| `input.gestures` | `true` | with three and four fingers on the touchpad, see [KEYBINDS.md](KEYBINDS.md#touchpad-and-touchscreen) |
| `input.layoutPerWindow` | `false` | each window remembers its keyboard layout |
| `input.touchpadOffWithMouse` | `false` | while a mouse is connected |
| `keyboardLight.offAfter` | `60` | seconds without input until the light goes off, `0` = never |
| `rotation.auto` | `true` | follow the tilt sensor |
| `rotation.output` | `""` | the screen to turn, as named by `hyprctl monitors`. Empty: the built-in one |
| `touch.edges` | `"tablet"` | swipes from the edges of the touchscreen: `never`, `tablet` (only in tablet mode) or `always` |
| `touch.fromLeft`, `fromRight`, `fromTop`, `fromBottom` | `"launcher"`, `"controlcenter"`, `"dashboard"`, `"keyboard"` | an [action](EXTENDING.md#actions) for each edge |
| `screenKeyboard.size` | `1.0` | |
| `screenKeyboard.push` | `true` | windows make room for it |
| `screenKeyboard.auto` | `true` | comes by itself for text fields of the shell, in tablet mode |

### Network, drives and updates

| Key | Default | Notes |
|---|---|---|
| `network.portal` | `true` | says so when a network wants a login, as in hotels |
| `network.hotspotName` | `""` | empty: the name of this laptop |
| `network.count` | `false` | counts how much data each network needs in a month |
| `network.limit` | `0` | says so when a network that you marked as limited has used that many GB in a month, `0` = never |
| `network.vpn` | `""` | the VPN that switches itself on in every network that you do not trust: its UUID (`nmcli connection` shows it), or `tailscale`, `mullvad`, `warp-cli`, `nordvpn` |
| `network.trusted` | `[]` | the networks where it stays off: names of Wi-Fis, or `"Cable"` |
| `drives.watch` | `true` | USB sticks, cards and disks |
| `drives.tell` | `true` | a notification for a new one |
| `drives.automount` | `false` | makes them readable at once |
| `drives.lowSpace` | `5` | warns when fewer GiB are left on the disk, `0` = never |
| `drives.health` | `true` | looks at the disk once a day, and warns before it fails |
| `updates.check` | `false` | **asks the internet:** the package servers, for updates |
| `updates.every` | `6` | hours |
| `updates.news` | `true` | with `check`: tells what archlinux.org wants you to know before an update |
| `updates.tell` | `25` | a notification from this many updates on, `0` = never |
| `updates.snapshot` | `true` | a snapshot of the system before an update, if Snapper or Timeshift is set up |

## `modes`

A mode changes several things at once and puts them back when it ends. Settings → Modes makes
them; `modes.list` is what it saves:

```json
"modes": { "list": [ {
    "name": "Work", "symbol": "work",
    "does": { "quiet": true, "volume": 20, "start": "thunderbird" },
    "when": { "days": [1, 2, 3, 4, 5], "from": "09:00", "to": "17:00" }
} ] }
```

`does` can have `quiet`, `awake`, `dark`, `night`, `gray`, `focus`, `bar` (hide it), `dock`,
`microphone`, `wifi` and `bluetooth` (all `true` or `false`), `volume` and `brightness` (percent),
`power` (`"power-saver"`, `"balanced"` or `"performance"`), `arrangement` (the name of one in
`windows.arrangements` that opens), and commands for its `start` and `end`.

`when` starts it by itself, if all of this is true: `from` and `to`, `days` (`0` = Sunday), `wifi`
(the name of a network), `screens` (another one is connected), `plugged` (`"in"` or `"out"`), `app`
(is open). Without `when` it starts from the control center, the launcher, or with a key for
the [action](EXTENDING.md#actions) `mode:Work`.

## `plugins` and `hooks`

`plugins.on` is the list of extensions that you switched on, `plugins.options` is what they
remember. `hooks.commands` runs your commands when something happens:

```json
"hooks": { "commands": [ { "event": "unplugged", "command": "pkill steam" } ] }
```

[EXTENDING.md](EXTENDING.md) explains both.

## Hyprland

What you change about Hyprland in the settings app (displays, touchpad, gaps, animations,
rules for apps, your own keys) is in `hyprland.json`. Only the changes are in there, and they
count more than your `hyprland.lua`. **Reset** in the app takes one out again, and what your
own file says counts once more. The app also writes `hyprland.lua` next to it, which is what
Hyprland reads. Do not edit that one, it is written again with every change.

What Aether asks of Hyprland itself is in a few small Lua files in
`~/.local/share/aether/hypr/`:

| File | What it does |
|---|---|
| `aether.lua` | loads the others |
| `aether-binds.lua` | the keys, see [KEYBINDS.md](KEYBINDS.md) |
| `aether-rules.lua` | blur and animations of the panels |
| `aether-layouts.lua` | two more ways to arrange windows: `lua:grid` and `lua:center` |
| `aether-laptop.lua` | gestures, the lid and tablet mode |
| `aether-startup.lua` | starts the shell |
| `aether-settings.lua` | loads what the settings app changed |
| `aether-keys.lua`, `aether-tools.lua` | helpers for the others |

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

## Starting over

```sh
aether reset
```

It asks first. Your old settings go to `~/.local/state/aether-before/`, so nothing is lost.
