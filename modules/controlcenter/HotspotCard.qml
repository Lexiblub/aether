import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The name and password of the hotspot, and a code that phones can scan. */
StyledRect {
    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    Component.onCompleted: Hotspot.refresh()

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.normal

        QrCode {
            Layout.alignment: Qt.AlignHCenter
            visible: text !== ""
            text: Hotspot.code
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            visible: Hotspot.on
            text: Hotspot.name
            font.weight: 600
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            visible: Hotspot.on
            text: Hotspot.password
            font.family: Appearance.font.mono
            color: Theme.overSurfaceVariant
        }
        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: Hotspot.error || (Hotspot.busy ? "One moment…" : Hotspot.on ? "" : "Shares the internet of this laptop with your phone and others. The internet has to come from a cable then, because the Wi-Fi card is busy.")
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.small
            color: Hotspot.error ? Theme.error : Theme.overSurfaceVariant
        }
        FirewallHint {
            Layout.fillWidth: true
            text: "The firewall keeps your guests out."
        }
    }
}
