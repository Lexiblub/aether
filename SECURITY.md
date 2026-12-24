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
- Everything is fetched over HTTPS from GitHub. `--ref <tag|commit>` pins an exact
  version; `aether update` shows the incoming commit log before applying it.
- The only file of yours that the installer edits is `hyprland.lua`: it gets one small
  marker-wrapped block at its top, added only with your confirmation, after a backup.
  Aether's own files go to `~/.local/share/aether` and `~/.config/aether`, with a link
  in `~/.config/quickshell` and `~/.local/bin` and one service in
  `~/.config/systemd/user`. `aether uninstall` removes all of them.
- We intentionally do **not** advertise `curl | sh`. Download, read, then run.

### Secrets
- AI provider API keys are stored in the **system keyring** via `secret-tool`
  (libsecret) under service `aether`. They are never written to config files, never
  logged, and never appear in `ps` output (keys are passed via stdin/env-file, not
  argv).
- The weather provider (Open-Meteo) requires no key. Location is a static
  user-entered coordinate, not IP geolocation.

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

### Clipboard history
- Entries carrying `x-kde-passwordManagerHint` (set by KeePassXC, Bitwarden, etc.)
  are **never stored**.
- History is stored by `cliphist` in `~/.cache/cliphist`, a folder only you can open.
  "Wipe clipboard" in the launcher's actions (`>`) clears it.

### Screen capture
- Every screenshot/recording triggers a visible notification. There is no silent
  capture path through Aether.
- Captures are saved under `~/Pictures/Screenshots` and `~/Videos/Recordings`
  (created 0700).

### Network
- Default network surface: **zero outbound calls**.
- Opt-in surfaces, each individually toggleable in settings: Open-Meteo (weather),
  Ollama on localhost (local AI), Anthropic/OpenAI APIs (cloud AI).
- One exception: some music players, Spotify for example, give the album cover as a web
  address. The control center loads the cover from there.
- Text from outside — notifications, window titles, Wi-Fi names, clipboard entries, AI
  answers — cannot make Aether load anything. Pictures in it are not fetched.
- No telemetry, no update phone-home (`aether update` is an explicit git pull).

### File permissions
- `~/.config/aether` and `~/.local/state/aether` are created `0700`: nobody else can
  open them, whatever the permissions of the files in them.
- Wi-Fi passwords go to NetworkManager through stdin, never through a command line,
  which other users could read.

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
