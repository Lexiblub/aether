import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "PRIVACY & SECURITY"

        OptionToggle {
            label: "Capture notifications"
            desc: "Show a visible notification on every screenshot and recording. Strongly recommended — this is your defense against silent capture."
            checked: Config.security.captureNotifications
            onToggled: v => Config.security.captureNotifications = v
        }

        OptionToggle {
            label: "Lock before suspend"
            desc: "Always lock the session before the system sleeps (fail closed)"
            checked: Config.security.lockBeforeSuspend
            onToggled: v => Config.security.lockBeforeSuspend = v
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
                color: Theme.onSurfaceVariant
            }
        }

        Guarantee { text: "Zero telemetry. The only network calls are the ones you enable: weather (Open-Meteo) and cloud AI providers." }
        Guarantee { text: "API keys live in the system keyring (libsecret). They are never written to config files and never appear in process arguments." }
        Guarantee { text: "The lock screen uses the ext-session-lock protocol and PAM. If the shell crashes while locked, the compositor keeps the session locked. There is no IPC unlock path." }
        Guarantee { text: "Clipboard entries marked sensitive by password managers are discarded before they ever reach the history database." }
        Guarantee { text: "Wi-Fi passwords and clipboard contents are passed to system tools via stdin, never via world-readable command lines." }
        Guarantee { text: "Config and state directories are created with 0700 permissions; captures and history files with 0600." }
    }
}
