# Extending Aether

From small to large:

- [Actions](#actions): everything that Aether can do, for keys, scripts, corners and buttons
- [Commands in the launcher](#commands-in-the-launcher): your own scripts
- [Menus for scripts](#menus-for-scripts): ask something, like with dmenu or rofi
- [Buttons in the bar](#buttons-in-the-bar): also with the scripts that you had for Waybar
- [When something happens](#when-something-happens): run a command when the charger is plugged in, for example
- [Extensions](#extensions): small programs in QML

## Actions

`aether actions` lists all of them, and `aether do <name>` does one. Some take something to
work with:

```sh
aether do darkMode
aether do timer "10 min tea"
aether do screenshotWindow
aether do scratchpad music          # one from Settings -> Windows
aether do translate "good morning"  # from the extension 'translate'
```

The same names work for the corners of the screen, for swipes on the touchscreen, in
Settings → Shortcuts, and in your own `~/.config/hypr/hyprland.lua`:

```lua
hl.bind("SUPER + F12", hl.dsp.global("aether:darkMode"))
```

What you make yourself has a name there, too: `aether do "mode:Work"` starts or ends your
[mode](CONFIGURING.md#modes) *Work*, and `aether do "arrangement:Work"` opens the apps that
you saved under that name.

## Commands in the launcher

Every script in `~/.config/aether/commands/` that you may run (`chmod +x`) shows up in the
launcher. A few lines at its top say how:

```sh
#!/bin/sh
# name: Back up my documents
# desc: To the disk in the drawer
# icon: backup
# words: copy save rsync
# terminal: yes

rsync -a --info=progress2 ~/Documents /run/media/$USER/Backup/
```

All of these lines are optional. `icon` is a name from
[Material Symbols](https://fonts.google.com/icons), `words` are other words to find it by,
and `terminal: yes` opens a terminal for it.

## Menus for scripts

`aether menu` shows the lines from its input in the launcher and prints the one that was
chosen. It ends with an error if nobody chose anything.

```sh
#!/bin/sh
# name: Open a project
folder=$(ls ~/Projects | aether menu -p "Which project?") || exit
kitty --directory ~/Projects/"$folder"
```

## Buttons in the bar

Settings → Bar → Your own buttons, or in `config.json`:

```json
"bar": {
    "buttons": [
        { "name": "mail", "icon": "mail", "command": "thunderbird" },
        { "name": "disk", "icon": "hard_drive", "text": "df -h --output=pcent / | tail -1", "every": 300,
          "command": "aether do cleanUp", "right": "baobab" }
    ]
}
```

| | |
|---|---|
| `command`, `right`, `middle` | what a click with each button of the mouse runs |
| `text` | a command. The button shows the first line that it prints |
| `every` | seconds until it runs again. Without it: once, and after each click |

If the output is JSON, Aether reads `text`, `tooltip`, `class` (`warning` and `critical`
change the color) and `icon`. That is what Waybar's own modules print, so you can keep
those scripts. A button without any text hides.

After that, put the button where you like it in the list of the bar's pieces. Its name
there is `own:mail`.

## When something happens

Settings → Extensions → Commands, or in `config.json`:

```json
"hooks": {
    "commands": [
        { "event": "online", "command": "[ \"$AETHER_VALUE\" = Office ] && aether do volumeMute" },
        { "event": "screenshot", "command": "cp \"$AETHER_VALUE\" ~/Nextcloud/" }
    ]
}
```

A shell runs the command. `$AETHER_EVENT` is the name of the event, and `$AETHER_VALUE`
tells more about it. Never put the value into the command itself: a Wi-Fi network can have
any name.

| Event | `$AETHER_VALUE` |
|---|---|
| `start` | |
| `lock`, `unlock` | |
| `plugged`, `unplugged` | |
| `batteryLow` | how much is left, in percent |
| `online` | the name of the Wi-Fi, or `cable` |
| `offline` | |
| `bluetooth` | the name of the device that connected |
| `screens` | the names of all screens |
| `workspace` | its name |
| `wallpaper` | the picture |
| `dark`, `light` | |
| `screenshot`, `recording` | the picture or the video |
| `timer` | the name of the timer or alarm |
| `tablet`, `laptop` | |
| `gameOn`, `gameOff` | |
| `mode` | the name of your mode that starts, or nothing when it ends |

You can make up events of your own and call them from a script:
`aether event backupDone "$folder"`.

## Extensions

Aether comes with some. They are off, and cost nothing before you switch them on in
Settings → Extensions or with `aether plugin on <name>`:

| | | Needs |
|---|---|---|
| `backups` | encrypted copies of your files on another disk or a server, by themselves. Of each day one copy stays, and all of them open as folders | `restic`, and `fuse3` to open them |
| `bookmarks` | the launcher finds the bookmarks of Firefox, Chromium and their relatives | `sqlite` for Firefox |
| `calm` | rain, the sea, a fire and more to mix, and files of yours. Stops by itself if you like | `mpv` |
| `cat` | a cat in the bar. The more the processor works, the faster it runs | |
| `containers` | starts and stops the containers and virtual machines of Docker, Podman, Distrobox and libvirt, and shows what they say | |
| `contents` | finds a text in your files: `in quarterly budget` in the launcher | `ripgrep`, or `ripgrep-all`, which also looks into PDFs and documents |
| `convert` | pictures, videos, sounds and documents into other formats, from the launcher | `imagemagick`, `ffmpeg`, `poppler`, `libreoffice`, depending on what |
| `cover` | while music plays, Aether takes its colors from the cover | `matugen` |
| `crosshair` | a mark in the middle of the screen, for games | |
| `dictate` | speak, and the text appears where the cursor is. Works on this laptop | `whisper.cpp`, and a model that it can load for you |
| `dictionary` | what a word means: `define serendipity` in the launcher, or a word that you selected | |
| `download` | saves videos, or only their sound, from the pages that yt-dlp knows | `yt-dlp`, `ffmpeg` |
| `engine` | the wallpapers that you have from the Workshop of Wallpaper Engine. Rests on battery | Wallpaper Engine in Steam, and `linux-wallpaperengine` from the AUR |
| `feeds` | headlines of the pages that you choose, in the bar, on the desktop and with `news` in the launcher | `python` |
| `games` | the launcher finds games from Steam, Lutris and Heroic | |
| `github` | notifications of GitHub, Codeberg and other servers with Forgejo or Gitea | the program `gh`, or a key |
| `graphics` | which graphics card works, for laptops with two of them | `supergfxctl` or `envycontrol`, both from the AUR |
| `home` | lights, scenes, heating and more of Home Assistant. Favorites become tiles, keys and corners | a key from Home Assistant |
| `hyprpm` | plugins of Hyprland itself, such as title bars: adds them, and switches them on and off | `hyprpm`, and `base-devel` to build them |
| `mail` | how many mails are unread, and from whom. For every service with IMAP | `python`, and a keyring for the password |
| `passwords` | copies or types passwords: `pw github` in the launcher | `pass` or `gopass`, `rbw` for Bitwarden, or `op` for 1Password |
| `phonescreen` | the screen of an Android phone in a window, to use it with the mouse and the keyboard. And its camera as a webcam | `scrcpy`, for the webcam also `v4l2loopback-dkms` |
| `prayer` | the Islamic prayer times of your place, calculated here, with a call if you like, the Islamic date and the direction to Makkah | |
| `prices` | shares, funds, currencies and crypto coins that you follow, in the bar and on the desktop | |
| `projects` | the launcher finds the projects of VS Code, Zed, JetBrains and their relatives, and folders with git in them | |
| `radio` | internet radio | `mpv` |
| `rgb` | the lights of keyboard and mouse take the color of the theme | `openrgb`, or `asusctl` |
| `saver` | a screensaver | |
| `seasons` | snow, rain, leaves, petals or fireflies on the desktop: with the season, or like outside. Rests on battery and behind windows | |
| `secondscreen` | a tablet, a phone or another laptop as a second screen, or to see and control this one | `wayvnc`, and a VNC app on the other device |
| `services` | what works in the background: what failed, start, stop and restart it, and what it says. `service bluetooth` in the launcher | |
| `share` | files to and from a phone, with a QR code | `python` |
| `song` | what song is this? | `songrec` |
| `speed` | how fast this network is, and how fast it was before | |
| `syncthing` | are your folders the same on all devices? Pause it, or open its page | `syncthing` |
| `tailscale` | your other devices: copy their addresses, log in, send files, go into the internet through one of them. `ts nas` in the launcher | `tailscale` |
| `translate` | selected text, text on the screen, or `tl good morning` in the launcher | `translate-shell` |
| `upload` | puts a file or a part of the screen on the internet and copies the link. And searches the web with a part of the screen | `perl-image-exiftool`, to take the place out of photos |
| `waves` | bars that dance to the music | `cava` |

If you need your files on a new laptop: install `restic`, and get the last backup back with
`restic -r <where to> restore latest --target /`. It asks for the password.

More of them come from a git repository, with `aether plugin add <address>`.

> **An extension is a program. It can do everything that you can do.** Read it before you
> switch it on, or trust the one who wrote it. Until then, Aether only reads its
> `plugin.json`.

### Write your own

An extension is a folder in `~/.config/aether/plugins/` with a `plugin.json` and a few QML
files. This one is complete. It throws a dice from the launcher, the bar and the control
center.

`~/.config/aether/plugins/dice/plugin.json`:

```json
{
    "name": "Dice",
    "description": "Throws a dice. Or type \"dice 20\" in the launcher.",
    "icon": "casino",
    "main": "Main.qml",
    "bar": "Bar.qml",
    "settings": "Settings.qml"
}
```

`Main.qml` works in the background as long as the extension is on:

```qml
import QtQuick
import qs.services

QtObject {
    id: root

    property int last: 0
    readonly property int sides: Plugins.option("dice", "sides", 6)

    function roll(sides: int): void {
        last = 1 + Math.floor(Math.random() * sides);
        Indicator.say("casino", `${last}`);
    }

    // For 'aether do rollDice 20', keys, corners, and among the actions of the launcher
    readonly property var actions: [
        { id: "rollDice", name: "Throw a dice", symbol: "casino", words: "random number game", run: arg => root.roll(parseInt(arg) || root.sides) }
    ]

    // For the control center
    readonly property var tiles: [
        { id: "dice", name: "Dice", icon: () => "casino", sub: () => root.last ? `${root.last}` : "Not yet", on: () => false, run: () => root.roll(root.sides) }
    ]

    // What the launcher shows for a text that somebody typed
    function results(text: string): var {
        const said = text.match(/^dice\s+(\d{1,6})$/i);
        return said ? [{ name: `Throw a dice with ${said[1]} sides`, symbol: "casino", score: 2000, run: () => root.roll(parseInt(said[1])) }] : [];
    }
}
```

`Bar.qml` is a piece of the bar:

```qml
import qs.modules.bar
import qs.services

BarButton {
    readonly property var dice: Plugins.mains["dice"]

    icon: "casino"
    text: dice?.last ? `${dice.last}` : ""
    hint: "Throw a dice"
    onClicked: dice?.roll(dice.sides)
}
```

`Settings.qml` is what opens below it in Settings → Extensions:

```qml
import qs.modules.settings
import qs.services

OptionSlider {
    label: "Sides"
    value: Plugins.option("dice", "sides", 6)
    from: 2; to: 20; stepSize: 1
    fmt: v => `${Math.round(v)}`
    onMoved: v => Plugins.setOption("dice", "sides", Math.round(v))
}
```

Then:

```sh
aether plugin on dice
aether do rollDice
aether log                  # tells where the mistakes are
```

After a change in one of the files, switch it off and on again, or run `aether restart`.

### Everything that can be in it

`plugin.json`: `name`, `description`, `icon`, `author`, `version`, `needs` (which program
has to be installed, only for people to read), and the names of up to four QML files:

| | |
|---|---|
| `main` | works in the background |
| `bar` | a piece of the bar. Start with `BarItem` or `BarButton` from `qs.modules.bar`. In the lists of the bar it is `plugin:<folder>` |
| `widget` | something for the desktop. `"card": false` leaves out the background, `"shadow": false` the shadow, which saves power if it moves |
| `settings` | its options |

What `main` may have:

| | |
|---|---|
| `actions` | a list of `{ id, name, desc, symbol, words, now(), run(argument) }`. `now()` tells how it is, such as "On" |
| `tiles` | a list of `{ id, name, icon(), sub(), on(), run() }` for the control center |
| `results(text)` | returns rows for the launcher, see below |
| `forFile(path)` | returns rows for a file that the launcher found |
| `media` | a `Component` that the music panel shows while something plays |
| `playing` | `true` while it plays something itself. If it has this, `media` is only shown then |

A row for the launcher is `{ name, desc, symbol, run() }`. It may also have:

| | |
|---|---|
| `score` | how well it fits, for its place in the list. `Plugins.rank(text, items, item => [item.name])` finds out: it returns `[{ item, score }]`, the best first |
| `key` | a name for it that stays the same, so that what you use often comes first |
| `more()` | returns rows for what else can be done with it |
| `stay` | `true`: the launcher stays open |
| `later` | `true`: `run()` waits until the launcher is gone, for example to type something into the window |
| `big` | `true`: larger |
| `alone` | `true`: nothing else is shown |

Useful things to call:

| | |
|---|---|
| `Plugins.option(id, key, otherwise)`, `Plugins.setOption(id, key, value)` | what it remembers |
| `Plugins.path(id, file)` | the path of a file in its folder, for scripts |
| `Plugins.settings(id)` | opens its options |
| `Regularly { minutes: 60; onDue: … }` from `qs.services` | says when it is time to ask a server again. Not without a network, with limited data or while the screen is locked |
| `OptionSecret { name: "…" }` from `qs.modules.settings` | a password that goes into the keyring. `scripts/secret.sh get <name>` prints it |
| `Apps.copy(text)`, `Apps.insert(text)`, `Apps.openWith(address)`, `Apps.terminal([command])` | |
| `Indicator.say(symbol, text)` | a short message at the lower edge |
| `Theme.primary`, `Theme.overSurface`, `Appearance.padding.normal`, … from `qs.config` | colors and sizes. They change with the settings |
| `Theme.raised(Theme.surfaceContainerHigh)` | the color for a tile on a panel. You can tell it from the panel, whatever shines through |
| `StyledText`, `TextButton`, `Card`, `Panel`, `MaterialIcon`, … from `qs.widgets` | |
| `model: Rows { of: main.things }` | for a `ListView` that changes while you look at it. The delegate gets the `index`. With `main.things.length` as the model, the list would jump back to its start each time |
| `StyledTextField { id: field }` | for a search, use `field.typed`, not `field.text`: it waits until no more letters come, so a slow laptop searches once. Call `field.catchUp()` before you use what was found, for Enter for example |

The extensions that come with Aether are in
[`plugins/`](../plugins), and they are good examples: `crosshair` is the smallest, `waves`
shows how to rest while nobody looks, and `share` has a panel of its own.

**Keep it light.** Aether is a single process. A timer that runs every second, or an
animation that nobody sees, costs battery all day. Run programs only when they are needed,
and stop them afterwards.

To share it, put the folder into a git repository. If its name starts with `aether-`, that
part is left out: `aether-dice` becomes `dice`.
