import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Processor, memory and battery. */
ColumnLayout {
    property var entry: ({})
    spacing: Appearance.padding.normal

    Component.onCompleted: SystemStats.watchers++
    Component.onDestruction: SystemStats.watchers--

    component Meter: RowLayout {
        id: meter
        property string icon
        property string label
        property real value
        spacing: Appearance.padding.normal

        MaterialIcon {
            text: meter.icon
            color: Theme.primary
        }
        ColumnLayout {
            spacing: 4
            RowLayout {
                StyledText {
                    Layout.preferredWidth: 150
                    text: meter.label
                    font.pixelSize: Appearance.font.small
                }
                StyledText {
                    text: `${Math.round(meter.value * 100)}%`
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
            Rectangle {
                implicitWidth: 190
                implicitHeight: 6
                radius: 3
                color: Theme.raised(Theme.surfaceContainerHighest)
                Rectangle {
                    width: parent.width * Math.min(1, meter.value)
                    height: parent.height
                    radius: 3
                    color: meter.value > 0.9 && meter.icon !== "battery_full" ? Theme.error : Theme.primary
                }
            }
        }
    }

    Meter {
        icon: "memory"
        label: SystemStats.temp > 0 ? `Processor, ${Math.round(SystemStats.temp)} °C` : "Processor"
        value: SystemStats.cpu
    }
    Meter {
        icon: "memory_alt"
        label: "Memory"
        value: SystemStats.mem
    }
    Meter {
        visible: Battery.present
        icon: "battery_full"
        label: "Battery"
        value: Battery.percent / 100
    }
}
