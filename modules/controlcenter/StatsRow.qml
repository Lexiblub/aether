import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

RowLayout {
    spacing: Appearance.padding.small

    component Stat: StyledRect {
        id: stat

        property alias icon: ic.text
        property real value: 0
        property string detail: ""

        Layout.fillWidth: true
        implicitHeight: 56
        radius: Appearance.rounding.normal
        color: Theme.raised(Theme.surfaceContainerHigh)

        RowLayout {
            anchors.centerIn: parent
            spacing: Appearance.padding.small

            MaterialIcon {
                id: ic
                font.pixelSize: Appearance.font.large
                color: stat.value > 0.85 ? Theme.error : Theme.overSurfaceVariant
            }

            ColumnLayout {
                spacing: 0

                StyledText {
                    text: `${Math.round(stat.value * 100)}%`
                    font.weight: 600
                }

                StyledText {
                    visible: text.length > 0
                    text: stat.detail
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }
    }

    Stat {
        icon: "memory"
        value: SystemStats.cpu
        detail: SystemStats.temp > 0 ? `${Math.round(SystemStats.temp)}°C` : "CPU"
    }

    Stat {
        icon: "database"
        value: SystemStats.mem
        detail: SystemStats.fmtBytes(SystemStats.memUsed)
    }
}
