# Security Policy

Aether is a desktop shell: it runs unsandboxed in your user session with access to
your files, clipboard, screen contents, and network state. That is true of *every*
desktop shell — the difference is how seriously the project treats that access.
This document is the contract.

## Threat model & guarantees

### Installation
- `install.sh` **refuses to run as root**. It uses `sudo` for two things: to install
  packages from Arch's own repositories (`pacman`), and to start the system services
  they bring (`systemctl enable --now`, and `udevadm trigger` for a tilt sensor). Each
  one is announced.
- At the end it offers programs that Aether can do more with (`aether extras`, the list is
  [data/extras.tsv](data/extras.tsv)). Nothing of that is installed unless you choose it. The
  few that are only in the AUR are marked, and come through your own AUR helper.
- Everything is fetched over HTTPS from GitHub. `--ref <tag|commit>` pins an exact
  version; `aether update` shows the incoming commit log before applying it.
- The only file of yours that the installer edits is `hyprland.lua`: it gets one small
  marker-wrapped block at its top, added only with your confirmation, after a backup.
  Aether's own files go to `~/.local/share/aether` and `~/.config/aether`, with a link
  in `~/.config/quickshell` and `~/.local/bin` and one service in
  `~/.config/systemd/user`. `aether uninstall` removes all of them. It keeps what you made
  yourself, such as your calendar, in `~/.local/share/aether-data`.
- Later, Aether edits the config of another program only if you ask for it: Settings →
  Appearance → "Colors for other programs", fonts and icons, default apps, and the login
  screen. A copy of what was there stays beside it, with the ending `.before-aether`.
- We intentionally do **not** advertise `curl | sh`. Download, read, then run.

### Secrets
- The keys of AI services and the passwords of extensions are stored in the **system keyring**
  via `secret-tool` (libsecret) under service `aether`. They are never written to a file of
  yours, never logged, and never appear in `ps` output (a pipe passes them to `curl`).
- The passwords of Wi-Fi and VPN connections go to NetworkManager through stdin, never
  through a command line, which other users could read. NetworkManager keeps them.
- The extension `passwords` reads from `pass`, `gopass`, `rbw` or `op`. It never writes a
  password down. One that it copied is marked as a secret, so that no clipboard history keeps
  it, and is gone after 45 seconds.
- The extension `phonescreen` lets a phone listen in the Wi-Fi only if you switch on "Also
  without the cable". The phone still asks before it obeys a new computer.
- `aether backup` writes only settings. There are no passwords and no keys in the file.
  Before `aether restore` changes anything, it lists every command and program in the file.
- Links to calendars often work like a password. They are in `config.json`, so they are
  also in a backup.

### Lock screen
- Implemented on the Wayland `ext-session-lock-v1` protocol via Quickshell's
  `WlSessionLock` and authenticates through **PAM** (`pam_unix` et al.).
- Fail-closed: if the shell process dies while locked, the compositor keeps the
  session locked (protocol guarantee — there is no "crash to unlocked desktop").
  Aether then starts again by itself and shows the lock screen.
- Before sleep, the laptop waits until the screen really is locked (`hypridle` holds
  a systemd inhibitor lock until then).
- Authentication attempts are rate-limited by PAM's own faillock configuration;
  Aether adds no bypass paths and caches no credentials.
- No command and no script can unlock: there is no such function in `aether` and none in
  its IPC interface. While locked, `aether do` does only what the lock screen offers
  anyway: sound, brightness, sleep and the like.
- The fingerprint reader is off until you switch it on. It works next to the password,
  through `fprintd` and a PAM file of its own.
- Others can see on the lock screen: the time, what plays, battery and network, and how many
  notifications wait, not what is in them. Settings → Security switches off each of these.

### Password dialog
- Aether is a polkit agent: it shows the dialog when a program needs more rights. The
  password goes to polkit's own helper, which checks it. Aether neither keeps nor logs it.
- The dialog says which program asks, and for what, in polkit's own words. If Aether itself
  asks, a sentence above them says why. If another agent runs already, Aether stays out of
  its way.
- For Arch, a password dialog that you close without an answer counts as a wrong password,
  and three wrong ones lock the account for ten minutes. Aether takes back exactly those
  (`faillock --user … --reset`, which your account may do by itself), and only if no wrong
  password was typed: neither there, nor before. It never does so while the screen is locked.

### Login screen (off until you install it)
- `aether login-screen install` sets up [greetd](https://sr.ht/~kennylevinsen/greetd/) and
  shows every step that needs `sudo`. `aether login-screen remove` puts back what was there.
- It runs as `greeter`, a system user without any rights. Its program files are a copy that
  belongs to root in `/usr/local/share/aether-greeter`, so a program that runs as you cannot
  change them. You can only write a small file with the look: colors, wallpaper, size.
- greetd and PAM check the password. The login screen only passes it on.
- Logging in without a password (`--auto`) is a choice of its own. If no disk is encrypted,
  it says what that means and asks again.
- If it does not start, greetd falls back to a plain text login.

### Extensions, and commands of your own
- An extension can do everything that you can do. It is off until you switch it on, and
  until then Aether reads nothing of it but the description in its `plugin.json`.
  `aether plugin update` shows what changed before it takes it.
- Your own commands run in a shell. What comes from outside (the name of a Wi-Fi network,
  the title of a song) reaches them as an environment variable, never as part of the
  command. Names from outside never become part of a path either.

### Clipboard history
- Entries carrying `x-kde-passwordManagerHint` (set by KeePassXC, Bitwarden, etc.)
  are **never stored**.
- History is stored by `cliphist` in `~/.cache/cliphist`, a folder only you can open.
  "Wipe clipboard" in the launcher's actions (`>`) clears it.

### Screen capture
- Every screenshot/recording triggers a visible notification. There is no silent
  capture path through Aether.
- The bar shows a dot while any program uses the microphone, the camera or your screen.
- Instant replay is off by default. While it is on, `gpu-screen-recorder` keeps the last
  seconds in memory, not on the disk, and stops while the screen is locked.
- Text recognition, QR codes and dictation work on this laptop. Nothing leaves it. So does
  the filter that takes the noise out of your microphone.
- When a program wants to see your screen, Hyprland's portal asks you first, whether in its own
  window or in the one of Aether (Settings → Capture). It only sees what you choose there. While
  the screen is locked, the one of Aether says no.
- Captures are saved under `~/Pictures/Screenshots` and `~/Videos/Recordings`
  (created 0700).

### Network
- No telemetry, and Aether never looks for its own updates: `aether update` is an explicit
  git pull.
- **As it is installed, Aether contacts nobody.** One exception: some music players, Spotify for
  example, give the album cover as a web address, and Aether loads the cover from there.
- Text from outside (notifications, window titles, Wi-Fi names, clipboard entries, AI
  answers) cannot make Aether load anything. Pictures in it are not fetched.
- Settings → Security lets you log in from other computers with SSH, off by default, and can
  limit that to keys. Then it writes one file, `/etc/ssh/sshd_config.d/10-aether.conf`.
- Settings → Security switches on a firewall, if ufw or firewalld is installed. Then nobody in the
  same network can connect to this laptop, except for what you use yourself: KDE Connect (ports
  1714 to 1764), files that you share with a QR code and a tablet as a second screen (47110 to 47119, only
  while you use that), and the guests of your hotspot.

Everything else is off until you switch it on, or happens only when you ask for it. This is
the complete list:

| What | Contacts | When |
|---|---|---|
| Weather | `api.open-meteo.com`, `air-quality-api.open-meteo.com` for the air, and `geocoding-api.open-meteo.com` for the search | once switched on. It gets the place that you chose; there is no guessing from your address |
| Exchange rates | `api.frankfurter.dev` | once switched on, once a day. It does not learn the amounts |
| Words of songs | `lrclib.net` | once switched on. It gets artist, title, album and length of what plays while you look at the words |
| Wallpapers | `wallhaven.cc`, `www.bing.com` | once switched on: when you search, and once a day for the picture of the day |
| Calendars | the addresses that you enter | once you enter one |
| Updates | the package servers of pacman, the AUR (`aur.archlinux.org`, through paru or yay), Flatpak's, those of [LVFS](https://fwupd.org) for firmware if you installed fwupd, and `archlinux.org` for the news | once switched on, or when you open the updates |
| Assistant | `127.0.0.1` for Ollama, `api.anthropic.com`, `api.openai.com` or the address that you give | once switched on, when you ask it something or want to see its models |
| A web page as an app | that page, for its picture | when you add one |
| Searching for programs (`+` in the launcher) | nobody: it searches the list that pacman has already | |
| Searching the web | nobody: your browser opens | |
| Extension `backups` | the disk or the server that you choose, through `restic` | once you chose one. Everything is encrypted before it leaves this laptop |
| Extension `dictionary` | `en.wiktionary.org` | when you look up a word. It gets the word |
| Extension `download` | the page behind the link, through `yt-dlp` | when you download something |
| Extension `feeds` | the pages that you enter | every hour, or as often as you choose. Pictures in them are not fetched |
| Extension `github` | `api.github.com`, or the server that you enter | every 5 minutes, or as often as you choose |
| Extension `home` | your Home Assistant | when you look at it, or switch something |
| Extension `mail` | the mail servers that you enter, encrypted | every 5 minutes, or as often as you choose. It reads who wrote and the subject, and changes nothing unless you mark a mail as read |
| Extension `prices` | `query1.finance.yahoo.com` | every 15 minutes, or as often as you choose, while something shows them. It gets the names of what you follow |
| Extension `radio` | `all.api.radio-browser.info` for the search, and the stations | when you search or listen |
| Extension `translate` | Google Translate, through `translate-shell` | when you ask for a translation. It gets the text |
| Extension `song` | Shazam, through `songrec` | when you ask. It gets a fingerprint of a few seconds of sound, not the sound |
| Extension `speed` | `speed.cloudflare.com` | when you measure. It sends random numbers |
| Extension `syncthing` | the Syncthing on this laptop | while you look at it |
| Extension `upload` | `litterbox.catbox.moe`, `catbox.moe`, `0x0.st`, or a command of yours: you choose | when you share something. **Everybody who knows the link can see the file.** For a search with a picture, the picture lies there for an hour, and your browser opens the search engine that you chose |
| Extension `dictate` | `huggingface.co` | when you load a model. Speech itself stays on this laptop |
| Extension `share` | opens a port in your own network | while you share something. Only those who know the random address can use it. The connection is not encrypted, and it ends after 15 quiet minutes |
| Extension `secondscreen` | opens a port in your own network, through `wayvnc` | while another device is a screen, which the bar shows. It needs the password, a new one each time. If the app on the other device can encrypt, the connection is encrypted |

### File permissions
- `~/.config/aether` and `~/.local/state/aether` are created `0700`: nobody else can
  open them, whatever the permissions of the files in them.
- Screenshots, recordings and the clipboard history are readable by you alone.
- How long you use which app (`time.screenTime`) and how much data each network needs
  (`network.count`) is counted in files in the same folder. Both are off by default. Nobody
  else gets them.

## Out of scope
- Compromise of the user account itself (a process running as you can already do
  everything Aether can).
- Hyprland/Quickshell/PAM vulnerabilities (report upstream — we'll ship mitigations
  where possible).

## Reporting a vulnerability

Open a **private** report via GitHub Security Advisories:
https://github.com/Lexiblub/aether/security/advisories/new

Please do not open public issues for exploitable bugs. You can expect an initial
response within 7 days. Fixes for confirmed vulnerabilities are released as soon as
possible and credited unless you prefer otherwise.
