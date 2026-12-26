# Keys and gestures

`Super + K` shows every key as it is on your system right now, also those of your own
config. `aether keys` prints the same in a terminal.

If your own Hyprland config uses one of the keys below, **yours wins**. Aether's moves
to the same key with `Ctrl` added: if you use `Super + C`, the control center is on
`Ctrl + Super + C`.

## Panels

| Keys | |
|---|---|
| `Super + Space` | launcher |
| `Super + Alt + Space` | all apps as large icons |
| `Super + C` | control center |
| `Super + D` | calendar, to-do, timers and notes |
| `Super + V` | clipboard history |
| `Super + .` | emoji and symbols |
| `Super + ,` | settings |
| `Super + Shift + W` | wallpaper and colors |
| `Super + P` | second screen or projector |
| `Super + O` | keyboard on the screen |
| `Super + A` | AI assistant |
| `Super + N` | do not disturb |
| `Super + K` | all keys |
| `Super + L` | lock |
| `Super + Escape` | power menu |
| `Ctrl + Shift + Escape` | task manager |
| `Super + Return` | terminal |

The `Super` key alone opens the launcher if you switch that on in Settings → Launcher.

## Windows and workspaces

| Keys | |
|---|---|
| `Alt + Tab`, `Alt + Shift + Tab` | next and previous window. Hold `Alt` and look at them |
| `` Alt + ` `` (above `Tab`) | the next window of the same app |
| `Super + Y` | jump to a window: each one shows a letter. With `Shift`, the letter swaps their places |
| `Super + U` | steer the pointer with the keys, see below |
| `Super + Z` | open the app again that you closed last |
| `Super + Tab` | all workspaces at once |
| `Super + X` | what to do with this window: float, pin, move, its app always like this… |
| `Super + H`, `Super + Shift + H` | put the window away, bring the last one back |
| `Super + Shift + P` | swap what the two screens show |
| `Super + Shift + D` | show the desktop, and go back |
| `Super + S`, `Super + Alt + S` | scratchpad, move the window there |
| `` Super + ` `` (left of the `1`) | drop-down terminal |
| `Super + G` | group windows like tabs, or take them apart |
| `Super + Shift + Space` | arrange the windows differently |
| `Super + Shift + F` | focus mode: only this window |
| `Super + Shift + arrows` | move the window |
| `Super + Ctrl + arrows` | resize the window |
| `Super + =`, `Super + -` | magnify the screen, and less again |

Opening apps, closing windows and going to a workspace with a number is up to your own
config. The starter config of the installer has them: `Super + Q` for a terminal,
`Super + W` closes the window, `Super + 1` to `0` for the workspaces, and `Super` with the
mouse moves and resizes windows.

### Without a touchpad or a mouse

`Super + U` lays your keyboard over the screen: the upper left of the screen is `1`, the lower
right is `/`. Press the key where you want to go, and the next one goes to the same place
within that part. Two keys get you to a button, three to a single line of text.

| Keys | |
|---|---|
| letters and digits | go there |
| arrows | a little further, with `Shift` very little, with `Ctrl` more |
| `Enter`, `Shift + Enter`, `Ctrl + Enter` | click, right-click, middle click |
| `Tab` | double-click |
| `Space` | hold the button. Go somewhere, and `Space` again lets it go, to select text for example |
| `Backspace` | one step back |
| `Super + U` again | the next screen |
| `Esc` | stop |

## Capture

| Keys | |
|---|---|
| `Super + Shift + S`, `Print` | screenshot of a part or a window |
| `Super + Shift + Alt + S`, `Shift + Print` | screenshot of the screen |
| `Alt + Print` | screenshot of the window |
| `Super + Shift + T` | copy text from the screen |
| `Super + Shift + R` | start or stop a recording |
| `Super + Shift + C` | color picker |

While you choose a part: `Tab` or `1` to `8` change what happens with it, `Enter` takes the
whole screen, `Esc` stops. The last two are for things that don't fit on the screen, and for
measuring:

- **Long screenshot:** choose the part that moves, and then scroll slowly. Aether puts the
  pieces together. It works with a mouse wheel, a touchpad and the keys, in any program.
- **Measure:** drag over something, and read how wide and high it is.

In the editor, each tool shows its letter when the pointer is on it. `1` to `8` choose a color,
`Ctrl + Z` takes back, `Ctrl + C` copies and `Ctrl + S` saves.

## Special keys on your laptop

These also work on the lock screen, except for those that open something.

| Keys | |
|---|---|
| Volume, mute, microphone | |
| Play, pause, next, previous | |
| Brightness | in small steps when it is dark |
| Keyboard light | Many laptops switch it by themselves; Aether shows the new level either way |
| Rotation lock | automatic rotation on or off (some 2-in-1s have this button) |
| Touchpad, display, calculator, search, settings, files, browser, mail | |
| Power button | the power menu, or what you chose in Settings → Power |

## Touchpad and touchscreen

| | |
|---|---|
| three fingers left or right | next workspace |
| three fingers up | all workspaces at once |
| three fingers down | put the window away |
| four fingers up | launcher |
| four fingers down | show the desktop |

A gesture in your own config wins here, too. On a touchscreen in tablet mode, swipe in from
an edge: launcher from the left, control center from the right, calendar from the top and the
keyboard from the bottom. Settings → Touch and tablet changes all of it.

## In the launcher

Move with `↑` and `↓`, `Enter` runs. `→` shows what else can be done with a result, and
`Alt + 1` to `9` run one directly. For an app, `→` also has its web page and *Remove it from
this laptop*. With files and copied things, you see what is in them on the right. The first
character that you type switches the mode:

| | |
|---|---|
| *(none)* | apps, settings, actions, windows, sums, and more |
| `/` | files and folders |
| `;` | clipboard history |
| `:` | emoji, symbols and text faces |
| `=` | calculator: `15% of 80`, `5 km in miles`, `0xff in dec`, `days until 24 dec` |
| `>` | everything that Aether can do |
| `#` | open windows |
| `%` | what to do with the current window |
| `?` | the web, with shortcuts such as `?yt cats` or `?aw pipewire` |
| `$` | run a command |
| `,` | your snippets |
| `+` | programs to install |
| `@` | other computers, from your SSH config |

It also understands sentences, without any mode:

| | |
|---|---|
| `timer 10 min tea` | |
| `alarm 7:30`, `alarm every monday 6:45` | |
| `remind me at 15:30 call Kim` | |
| `remind me every 45m drink` | quietly, again and again. Also `every 2 hours`, `every 3 days at 9:00` |
| `event tomorrow 15:00 dentist` | goes into your calendar |
| `todo buy milk`, `note an idea` | |
| `shutdown in 45 min`, `turn off at 23:30` | |
| `yt lofi` | the shortcuts for the web, also without the `?` |
| `time in tokyo`, `15:00 london in tokyo`, `3pm new york` | what time it is elsewhere |
| `password 24`, `uuid` | new ones, and Enter copies them |
| `coin`, `roll 2d6`, `random 1-100`, `choose pizza, soup or salad` | |
| `upper`, `lower`, `title`, `reverse`, `count` and a text | changes it, or counts its letters and words |
| `base64`, `unbase64`, `urlencode`, `urldecode`, `md5` and a text | |
| `lorem 40` | that many words that mean nothing |
| `qr https://example.org` | a QR code. `qr` alone shows what you copied |
| `man rsync` | its manual, in a terminal |
| `kill firefox` | the task manager, with that search |

Some extensions add words of their own, once you switch them on: `define serendipity`,
`tl good morning`, `pw github`, `in quarterly budget`, `news`, `service bluetooth`, `ts nas`.

## In the other panels

`Esc` closes them.

- **All workspaces at once:** arrows and `Enter`, or `1` to `9`. Drag windows with the
  mouse. Any letter starts a search in the launcher.
- **Power menu:** `←`, `→` and `Enter`. Log out, restart and shut down ask once more: press
  `Enter` again.
- **Choosing a file:** type to search, or type a path that starts with `/` or `~`.
  `Backspace` goes up. `Ctrl + H` shows hidden files.

## Changing keys

**Settings → Shortcuts** has all of them. There you can change them, add your own for any
action or command, and see when two want the same key. Some actions have no key until you
give them one: *Ask about the selected text*, *Ask about a part of the screen*, *Read the
selected text aloud*, *Join the video meeting*, *Long screenshot*, and many more.

In your own `~/.config/hypr/hyprland.lua` it looks like this:

```lua
hl.bind("SUPER + F1", hl.dsp.global("aether:launcher"))           -- a panel or an action
hl.bind("Print", hl.dsp.exec_cmd("~/.local/bin/aether shot"))     -- an 'aether' command
```

`aether keys --names` lists the names that can follow `aether:`.

To change Aether's own list instead, copy the file that defines it and edit your copy:

```sh
mkdir -p ~/.config/aether/hypr
cp ~/.local/share/aether/hypr/aether-binds.lua ~/.config/aether/hypr/
```

Run `hyprctl reload` once. From then on, your copy is used instead of the original, and
Hyprland applies every change as soon as you save. Updates leave your copy alone. A line
in it looks like this. Change the keys on the left, or remove the line:

```lua
panel("SUPER + Space", "launcher", "Launcher")
```
