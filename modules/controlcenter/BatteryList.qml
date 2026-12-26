import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** What the battery did, what empties it, and the batteries of other things. */
StyledRect {
    id: root

    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    Component.onCompleted: Procs.watchers++
    Component.onDestruction: Procs.watchers--

    readonly property var hungry: Procs.byApp(Procs.list).filter(p => p.cpu >= 0.01).sort((a, b) => b.cpu - a.cpu).slice(0, 3)

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.normal

        BatteryChart {
            Layout.fillWidth: true
            visible: Battery.present
        }

        StyledText {
            text: root.hungry.length ? "Needs the most right now" : "No app needs much right now"
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
        Repeater {
            model: root.hungry.length

            RowLayout {
                id: app
                required property int index
                readonly property var info: root.hungry[index] ?? ({ name: "", cpu: 0 })
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                AppIcon {
                    name: Windows.icon(app.info.name)
                    size: 20
                }
                StyledText {
                    Layout.fillWidth: true
                    text: app.info.name
                }
                StyledText {
                    text: `${Math.round(app.info.cpu * 100)}% of the processor`
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }

        RowLayout {
            id: card
            property string users: ""
            property string name: ""
            Layout.fillWidth: true
            visible: name !== ""
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: "developer_board"
                color: Theme.tertiary
            }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.font.small
                text: `The second graphics card is awake${card.users ? ` because of ${card.users}` : ""}. That needs a lot of power. (${card.name})`
            }

            Process {
                // The one that does not draw the desktop sleeps, as long as no program uses it
                running: true
                command: ["sh", "-c", `
                    for d in /sys/bus/pci/devices/*; do
                        case "$(cat "$d/class")" in 0x03*) ;; *) continue ;; esac
                        [ "$(cat "$d/boot_vga" 2>/dev/null)" = 0 ] || [ "$(cut -c1-6 "$d/class")" = 0x0302 ] || continue
                        [ "$(cat "$d/power/runtime_status" 2>/dev/null)" = active ] || continue
                        lspci -s "\${d##*/}" 2>/dev/null | sed -E 's/^[^:]*: *//; s/^[^:]*: //; s/ \\(rev .*//; s/.*\\[(.*)\\].*/\\1/'
                        set -- -lname '/dev/nvidia[0-9]*'
                        for n in "$d"/drm/*; do set -- "$@" -o -lname "/dev/dri/\${n##*/}"; done
                        find /proc/[0-9]*/fd \\( "$@" \\) 2>/dev/null | cut -d/ -f3 | sort -u | while read -r p; do cat "/proc/$p/comm"; done | grep -vxE 'Hyprland|\\.?quickshell.*|qs' | sort -u | head -4 | paste -sd ,
                        break
                    done`]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const [name, users] = text.split("\n");
                        card.users = (users ?? "").replace(/,/g, ", ");
                        card.name = name;
                    }
                }
            }
        }

        StyledText {
            visible: Battery.others.length > 0
            text: "Other batteries"
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
        Repeater {
            model: Battery.others.length

            RowLayout {
                id: other
                required property int index
                readonly property var info: Battery.others[index] ?? ({ icon: "", name: "", percent: 0 })
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: other.info.icon
                    font.pixelSize: Appearance.font.large
                    color: other.info.percent <= 10 ? Theme.error : Theme.overSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    text: other.info.name
                }
                StyledText {
                    text: `${other.info.percent}%${other.info.charging ? ", charging" : ""}`
                    font.pixelSize: Appearance.font.small
                    color: other.info.percent <= 10 ? Theme.error : Theme.overSurfaceVariant
                }
            }
        }

        TextButton {
            Layout.alignment: Qt.AlignRight
            kind: "plain"
            icon: "settings"
            text: "Power settings"
            onClicked: Visibilities.open("settings", "power")
        }
    }
}
