import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "PRIVACY & SECURITY"

        OptionToggle {
            label: "Lock before suspend"
            desc: "Always lock the session before the system sleeps (fail closed)"
            checked: Config.security.lockBeforeSuspend
            onToggled: v => Config.security.lockBeforeSuspend = v
        }
    }

    SettingsGroup {
        title: "YOU"

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.large

            Face {
                id: face
                size: 64
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: Quickshell.env("USER")
                    font.weight: 600
                }
                StyledText {
                    Layout.fillWidth: true
                    text: face.visible ? "Your picture is on the lock screen" : "The lock screen can show a picture of you"
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
            IconButton {
                visible: face.visible
                icon: "delete"
                onClicked: painter.run(["mv", "-f", `${Paths.home}/.face`, `${Paths.home}/.face.old`])
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            TextButton {
                icon: "add_a_photo"
                text: "Choose a picture"
                onClicked: pictures.choose("Your picture", ["Pictures (*.png *.jpg *.jpeg *.webp *.avif)"], file => painter.run(["install", "-m", "644", "--", file, `${Paths.home}/.face`]))
            }
            TextButton {
                icon: "key"
                text: "Change your password"
                onClicked: Apps.terminal(["passwd"], true)
            }
            TextButton {
                visible: finger.reader
                icon: "fingerprint"
                text: "Teach it a finger"
                onClicked: Apps.terminal(["fprintd-enroll"], true)
            }
        }
        FilePicker {
            id: pictures
        }
        Process {
            id: painter
            function run(words): void {
                command = words;
                running = true;
            }
            onExited: Session.lookForFace()
        }
    }

    SettingsGroup {
        id: wall
        property string name: ""        // of the firewall, "" = there is none
        property bool on: false
        title: "FIREWALL"

        Process {
            id: wallLooker
            running: true
            command: [`${Paths.scripts}/firewall.sh`, "status"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const said = text.trim().split(" ");
                    wall.name = said[0];
                    wall.on = said[1] === "on";
                }
            }
        }
        Process {
            id: wallSwitch
            onExited: wallLooker.running = true
        }
        OptionToggle {
            enabled: wall.name !== "" && wall.name !== "rules" && !wallSwitch.running
            label: "Keep others out"
            desc: wall.name === "" ? "Needs the package ufw or firewalld" : wall.name === "rules" ? "You have rules of your own for nftables or iptables" : `Nobody in the same network can connect to a program on this laptop. ${wall.name} does the work`
            checked: wall.on
            onToggled: v => {
                wallSwitch.command = [`${Paths.scripts}/firewall.sh`, v ? "on" : "off"];
                wallSwitch.running = true;
            }
        }
    }

    SettingsGroup {
        title: "LOCK SCREEN"

        OptionToggle {
            label: "Unlock with a finger"
            desc: finger.text
            enabled: finger.usable || Config.lock.fingerprint
            checked: Config.lock.fingerprint
            onToggled: v => Config.lock.fingerprint = v

            Process {
                id: finger
                property bool usable: false
                property bool reader: false     // there is one, with or without a finger that it knows
                property string text: "Next to your password"
                running: true
                command: ["sh", "-c", 'command -v fprintd-list >/dev/null || exit 3; timeout 6 fprintd-list "$(id -un)" 2>&1']
                stdout: StdioCollector { id: fingers }
                onExited: code => {
                    usable = / - #\d+: /.test(fingers.text);
                    reader = code !== 3 && !/No devices/i.test(fingers.text);
                    text = usable ? "Next to your password. For logging in and sudo, see the wiki of Arch about fprint"
                        : code === 3 ? "Needs the package fprintd, and a reader for fingerprints"
                        : /No devices/i.test(fingers.text) ? "This laptop has no reader that fprintd knows" : "Teach it a finger first, with the button above";
                }
            }
        }
        OptionToggle {
            label: "Clock"
            checked: Config.lock.showClock
            onToggled: v => Config.lock.showClock = v
        }
        OptionToggle {
            label: "Battery, network and notifications"
            desc: "Only how many notifications there are and from which apps, never what they say"
            checked: Config.lock.status
            onToggled: v => Config.lock.status = v
        }
        OptionToggle {
            label: "Music"
            desc: "What plays, with its buttons"
            checked: Config.lock.media
            onToggled: v => Config.lock.media = v
        }
        OptionToggle {
            label: "Buttons for sleep, restart and shut down"
            checked: Config.lock.power
            onToggled: v => Config.lock.power = v
        }
        OptionToggle {
            label: "Blur the wallpaper"
            checked: Config.lock.blurWallpaper
            onToggled: v => Config.lock.blurWallpaper = v
        }
    }

    SettingsGroup {
        id: login
        property string state: ""
        title: "LOGIN SCREEN"

        Process {
            running: true
            command: [`${Paths.scripts}/login-screen.sh`, "status"]
            stdout: StdioCollector {
                onStreamFinished: login.state = text.trim()
            }
        }
        Note {
            text: login.state.startsWith("installed") ? "You have the one that looks like Aether. It follows your colors, wallpaper, picture and keyboard layout."
                : "What you see before you log in can look like Aether, too. It needs the package greetd, and takes the place of SDDM, GDM or what you have. A terminal opens and asks before it changes anything."
        }
        Note {
            visible: login.state.includes("another version")
            text: "It comes from an older version of Aether. Set it up again to bring it up to date."
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            TextButton {
                icon: "login"
                text: login.state.startsWith("installed") ? "Set it up again" : "Set it up"
                onClicked: Apps.terminal([`${Paths.data}/bin/aether`, "login-screen", "install"], true)
            }
            TextButton {
                visible: login.state.startsWith("installed")
                kind: "plain"
                icon: "undo"
                text: "Back to the one before"
                onClicked: Apps.terminal([`${Paths.data}/bin/aether`, "login-screen", "remove"], true)
            }
        }
    }

    SettingsGroup {
        title: "WHAT AETHER GUARANTEES"

        component Guarantee: RowLayout {
            property alias text: t.text
            Layout.fillWidth: true
            spacing: Appearance.padding.normal

            MaterialIcon {
                Layout.alignment: Qt.AlignTop
                text: "verified_user"
                font.pixelSize: Appearance.font.large
                color: Theme.primary
            }
            StyledText {
                id: t
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        Guarantee { text: "Zero telemetry. Aether only asks the internet for what you switch on or ask for: weather, calendars from the web, updates, wallpapers, lyrics, exchange rates, the assistant, and some extensions. SECURITY.md lists each address. If your music player gives a web address for the album cover, the cover is loaded from there." }
        Guarantee { text: "API keys live in the system keyring (libsecret). They are never written to config files and never appear in process arguments." }
        Guarantee { text: "The lock screen uses the ext-session-lock protocol and PAM. If the shell crashes while locked, the compositor keeps the session locked. There is no IPC unlock path." }
        Guarantee { text: "Every screenshot and recording shows a notification. Nothing is captured silently." }
        Guarantee { text: "Clipboard entries marked sensitive by password managers are discarded before they ever reach the history database." }
        Guarantee { text: "Wi-Fi passwords and clipboard contents are passed to system tools via stdin, never via world-readable command lines." }
        Guarantee { text: "Config and state directories are created with 0700 permissions; captures and history files with 0600." }
    }
}
