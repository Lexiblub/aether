# Security Policy

Aether is a desktop shell: it runs unsandboxed in your user session with access to
your files, clipboard, screen contents, and network state. That is true of *every*
desktop shell — the difference is how seriously the project treats that access.
This document is the contract.

## Threat model & guarantees

### Installation
- `install.sh` **refuses to run as root**. Privilege escalation happens only through
  `sudo pacman` for package installation, and each escalation is announced.
- Everything is fetched over HTTPS from GitHub. `--ref <tag|commit>` pins an exact
  version; `aether update` shows the incoming commit log before applying it.
- The installer never edits dotfiles outside `~/.config/aether/` except for one
  marker-wrapped `source` line in `hyprland.conf`, added only with your confirmation.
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
- Authentication attempts are rate-limited by PAM's own faillock configuration;
  Aether adds no bypass paths and caches no credentials.

### Clipboard history
- Entries carrying `x-kde-passwordManagerHint` (set by KeePassXC, Bitwarden, etc.)
  are **never stored**.
- History is stored by `cliphist` in `~/.cache/cliphist/db` (mode 0600). A
  "clear history" action and a max-age option are exposed in settings.

### Screen capture
- Every screenshot/recording triggers a visible notification. There is no silent
  capture path through Aether.
- Captures are saved under `~/Pictures/Screenshots` and `~/Videos/Recordings`
  (created 0700).

### Network
- Default network surface: **zero outbound calls**.
- Opt-in surfaces, each individually toggleable in settings: Open-Meteo (weather),
  Ollama on localhost (local AI), Anthropic/OpenAI APIs (cloud AI).
- No telemetry, no update phone-home (`aether update` is an explicit git pull).

### File permissions
- `~/.config/aether` and `~/.local/state/aether` are created `0700`; files `0600`.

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
