import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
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
                property string text: "Next to your password"
                running: true
                command: ["sh", "-c", 'command -v fprintd-list >/dev/null || exit 3; timeout 6 fprintd-list "$(id -un)" 2>&1']
                stdout: StdioCollector { id: fingers }
                onExited: code => {
                    usable = / - #\d+: /.test(fingers.text);
                    text = usable ? "Next to your password. For logging in and sudo, see the wiki of Arch about fprint"
                        : code === 3 ? "Needs the package fprintd, and a reader for fingerprints"
                        : /No devices/i.test(fingers.text) ? "This laptop has no reader that fprintd knows" : "Teach it a finger first: run fprintd-enroll in a terminal";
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

        Guarantee { text: "Zero telemetry. The only network calls are the ones you enable: weather (Open-Meteo) and cloud AI providers. If your music player gives a web address for the album cover, the cover is loaded from there." }
        Guarantee { text: "API keys live in the system keyring (libsecret). They are never written to config files and never appear in process arguments." }
        Guarantee { text: "The lock screen uses the ext-session-lock protocol and PAM. If the shell crashes while locked, the compositor keeps the session locked. There is no IPC unlock path." }
        Guarantee { text: "Every screenshot and recording shows a notification. Nothing is captured silently." }
        Guarantee { text: "Clipboard entries marked sensitive by password managers are discarded before they ever reach the history database." }
        Guarantee { text: "Wi-Fi passwords and clipboard contents are passed to system tools via stdin, never via world-readable command lines." }
        Guarantee { text: "Config and state directories are created with 0700 permissions; captures and history files with 0600." }
    }
}
