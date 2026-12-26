import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

StyledRect {
    id: root

    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    Component.onDestruction: {
        BluetoothSvc.search(false);
        BluetoothSvc.show(false);
    }

    component DeviceRow: StyledRect {
        id: row

        property var device
        property string note: ""
        signal chosen()

        Layout.fillWidth: true
        implicitHeight: 40
        radius: Appearance.rounding.normal
        color: device?.connected ? Theme.primaryContainer : "transparent"

        StateLayer {
            onClicked: row.chosen()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Appearance.padding.normal
            anchors.rightMargin: Appearance.padding.small
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: Icons.bluetooth(row.device?.icon ?? "")
                font.pixelSize: Appearance.font.large
                color: row.device?.connected ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
            }
            StyledText {
                Layout.fillWidth: true
                text: row.device?.name || row.device?.address || ""
                color: row.device?.connected ? Theme.overPrimaryContainer : Theme.overSurface
            }
            StyledText {
                visible: text !== ""
                text: row.note || (row.device?.batteryAvailable ? `${Math.round(row.device.battery * 100)}%` : "")
                font.pixelSize: Appearance.font.small
                color: row.device?.connected ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
            }
            IconButton {
                id: more
                visible: row.device?.paired ?? false
                icon: "more_vert"
                iconSize: Appearance.font.normal
                onClicked: menu.open(more, [
                    { name: row.device.connected ? "Disconnect" : "Connect", symbol: row.device.connected ? "link_off" : "link", run: () => BluetoothSvc.toggleDevice(row.device) },
                    { name: "Connect by itself", symbol: "sync", checked: row.device.trusted, run: () => row.device.trusted = !row.device.trusted },
                    { name: "Forget it", symbol: "delete", danger: true, line: true, run: () => row.device.forget() }
                ])
            }
        }
    }

    ContextMenu {
        id: menu
        side: Edges.Bottom
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        // ----- a question from the device that you pair -----
        StyledRect {
            Layout.fillWidth: true
            visible: BluetoothSvc.question !== null
            implicitHeight: ask.implicitHeight + Appearance.padding.large * 2
            color: Theme.raised(Theme.surfaceContainerHigh, Theme.surfaceContainerLow)

            readonly property var question: BluetoothSvc.question ?? ({ kind: "", code: "" })
            readonly property string who: (BluetoothSvc.pairing ?? BluetoothSvc.devices.find(d => d.connected && !d.paired))?.name || "the other device"
            onQuestionChanged: {
                code.clear();
                if (question.kind === "enter")
                    code.forceActiveFocus();
            }
            id: box

            ColumnLayout {
                id: ask
                anchors.fill: parent
                anchors.margins: Appearance.padding.large
                spacing: Appearance.padding.normal

                StyledText {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: ({ confirm: `Does ${box.who} show this number, too?`, show: `Type this on ${box.who}, then press Enter there:`,
                        enter: `Which code does ${box.who} show? For older devices it is often 0000 or 1234.`, allow: `Allow ${box.who} to connect?` })[box.question.kind] ?? ""
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    visible: box.question.code !== ""
                    text: box.question.code
                    font.pixelSize: Appearance.font.huge
                    font.family: Appearance.font.mono
                    font.letterSpacing: 4
                }
                StyledTextField {
                    id: code
                    Layout.fillWidth: true
                    visible: box.question.kind === "enter"
                    placeholderText: "Code"
                    onAccepted: BluetoothSvc.answer(text)
                }
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Appearance.padding.small

                    TextButton {
                        kind: "plain"
                        text: box.question.kind === "confirm" || box.question.kind === "allow" ? "No" : "Cancel"
                        onClicked: BluetoothSvc.cancel()
                    }
                    TextButton {
                        visible: box.question.kind !== "show"
                        kind: "filled"
                        text: box.question.kind === "enter" ? "Pair" : "Yes"
                        onClicked: BluetoothSvc.answer(box.question.kind === "enter" ? code.text : "yes")
                    }
                }
            }
        }

        StyledText {
            visible: BluetoothSvc.paired.length > 0
            text: "Your devices"
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }

        Repeater {
            model: ScriptModel {
                values: BluetoothSvc.paired
            }

            DeviceRow {
                required property var modelData
                device: modelData
                onChosen: BluetoothSvc.toggleDevice(modelData)
            }
        }

        // ----- new ones -----
        RowLayout {
            Layout.fillWidth: true
            visible: BluetoothSvc.powered

            StyledText {
                Layout.fillWidth: true
                text: BluetoothSvc.searching ? "Looking for new devices…" : "New devices"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            TextButton {
                implicitHeight: 30
                kind: BluetoothSvc.searching ? "tonal" : "plain"
                icon: BluetoothSvc.searching ? "stop" : "bluetooth_searching"
                text: BluetoothSvc.searching ? "Stop" : "Search"
                onClicked: BluetoothSvc.search(!BluetoothSvc.searching)
            }
            TextButton {
                implicitHeight: 30
                kind: BluetoothSvc.listening ? "tonal" : "plain"
                icon: "visibility"
                text: BluetoothSvc.listening ? "Visible" : "Be visible"
                onClicked: BluetoothSvc.show(!BluetoothSvc.listening)
                Hint {
                    text: `So that a phone can find "${BluetoothSvc.adapter?.name ?? ""}" and pair from there`
                }
            }
        }

        Repeater {
            model: ScriptModel {
                values: BluetoothSvc.searching || BluetoothSvc.pairing ? BluetoothSvc.found : []
            }

            DeviceRow {
                required property var modelData
                device: modelData
                note: BluetoothSvc.pairing === modelData || modelData.pairing ? "Pairing…" : "Pair"
                onChosen: {
                    if (!BluetoothSvc.pairing)
                        BluetoothSvc.pair(modelData);
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.Wrap
            text: BluetoothSvc.failed || (!BluetoothSvc.powered ? "Bluetooth is off" : BluetoothSvc.searching && BluetoothSvc.found.length === 0 ? "Put the other device into pairing mode. On headphones, often: hold the button until it blinks." : "")
            color: BluetoothSvc.failed ? Theme.error : Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}
