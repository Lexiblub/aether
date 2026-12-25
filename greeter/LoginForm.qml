import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.keyboard
import qs.services
import qs.utils
import qs.widgets

/** The clock, who you are, and the field for the password. */
Item {
    id: root

    required property var main
    property string face: ""

    function send(): void {
        if (main.busy || !field.text)
            return;
        main.answer(field.text);
        field.text = "";
    }

    Component.onCompleted: {
        field.forceActiveFocus();
        KeyboardLayout.refresh();
    }

    Connections {
        target: root.main
        function onWrong(): void {
            shake.start();
            field.forceActiveFocus();
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    ContextMenu {
        id: menu
        side: Edges.Top
    }

    ColumnLayout {
        readonly property real room: root.height - (keys.active ? keys.height + 30 : 0)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(Appearance.padding.larger, (room - height) / 2)
        spacing: Appearance.padding.larger

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(clock.date, Config.bar.clock24h ? "HH:mm" : "hh:mm AP")
            font.pixelSize: 88
            font.weight: 700
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -Appearance.padding.larger
            text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
            font.pixelSize: Appearance.font.large
            color: Theme.overSurfaceVariant
        }
        ClippingRectangle {
            Layout.alignment: Qt.AlignHCenter
            visible: root.face !== ""
            implicitWidth: 88
            implicitHeight: 88
            radius: 44
            color: "transparent"
            Image {
                anchors.fill: parent
                source: root.face
                sourceSize: Qt.size(176, 176)
                fillMode: Image.PreserveAspectCrop
            }
        }
        StyledRect {
            id: who

            readonly property bool choice: root.main.users.length > 1

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: name.implicitWidth + 2 * Appearance.padding.large
            implicitHeight: name.implicitHeight + 2 * Appearance.padding.normal
            radius: Appearance.rounding.full
            color: "transparent"

            StateLayer {
                visible: who.choice && !root.main.busy
                onClicked: menu.open(who, root.main.users.map(u => ({ name: u.name, symbol: "person", checked: u.id === root.main.user, run: () => root.main.choose(u.id) })))
            }
            RowLayout {
                id: name
                anchors.centerIn: parent
                spacing: Appearance.padding.small
                StyledText {
                    text: root.main.userNow?.name ?? "No user"
                    font.pixelSize: Appearance.font.large
                    font.weight: 600
                }
                MaterialIcon {
                    visible: who.choice
                    text: "expand_more"
                }
            }
        }

        StyledRect {
            id: pill

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 340
            implicitHeight: 56
            radius: Appearance.rounding.full
            color: Theme.alpha(Theme.surfaceContainerHigh, 0.9)
            border.width: 2
            border.color: root.main.failed ? Theme.error : Theme.primary

            SequentialAnimation {
                id: shake
                NumberAnimation { target: pill; property: "Layout.leftMargin"; to: 24; duration: 60 }
                NumberAnimation { target: pill; property: "Layout.leftMargin"; to: -24; duration: 60 }
                NumberAnimation { target: pill; property: "Layout.leftMargin"; to: 12; duration: 50 }
                NumberAnimation { target: pill; property: "Layout.leftMargin"; to: 0; duration: 50 }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Appearance.padding.large
                anchors.rightMargin: Appearance.padding.normal
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: root.main.busy ? "more_horiz" : "lock"
                    color: Theme.primary
                }
                TextInput {
                    id: field
                    Layout.fillWidth: true
                    enabled: !root.main.busy
                    echoMode: root.main.readable ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "●"
                    color: Theme.overSurface
                    font.family: Appearance.font.family
                    font.pixelSize: Appearance.font.large
                    focus: true
                    clip: true
                    onAccepted: root.send()
                    onTextChanged: {
                        if (text)
                            root.main.failed = false;
                    }
                    onEnabledChanged: {
                        if (enabled)
                            forceActiveFocus();
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_CapsLock)
                            KeyboardLayout.capsPressed();
                    }

                    StyledText {
                        visible: !field.text && !root.main.busy
                        text: root.main.other ? "Your answer" : "Password"
                        color: Theme.overSurfaceVariant
                    }
                }
                IconButton {
                    icon: "arrow_forward"
                    enabled: !root.main.busy && field.text.length > 0
                    onClicked: root.send()
                }
            }
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: 420
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: root.main.failed ? "That was not right" : KeyboardLayout.capsLock ? "Caps Lock is on" : root.main.said || " "
            color: root.main.failed ? Theme.error : Theme.overSurfaceVariant
        }
    }

    // ----- the corners -----

    RowLayout {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Appearance.padding.large
        visible: !keys.active
        spacing: Appearance.padding.small

        TextButton {
            id: what
            visible: root.main.sessions.length > 1
            kind: "plain"
            icon: "desktop_windows"
            text: root.main.sessionNow?.name ?? ""
            onClicked: menu.open(what, root.main.sessions.map(s => ({ name: s.name, symbol: "desktop_windows", checked: s.file === root.main.session, run: () => root.main.session = s.file })))
        }
        TextButton {
            visible: KeyboardLayout.list.length > 1
            kind: "plain"
            icon: "keyboard"
            text: KeyboardLayout.code
            onClicked: KeyboardLayout.next()
        }
    }
    RowLayout {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Appearance.padding.large
        visible: !keys.active
        spacing: Appearance.padding.small

        IconButton {
            icon: "keyboard_alt"
            onClicked: keys.active = true
        }
        TextButton {
            kind: "plain"
            icon: "dark_mode"
            text: "Sleep"
            onClicked: Quickshell.execDetached(["systemctl", "suspend"])
        }
        TextButton {
            kind: "plain"
            icon: "restart_alt"
            text: "Restart"
            onClicked: Quickshell.execDetached(["systemctl", "reboot"])
        }
        TextButton {
            kind: "plain"
            icon: "power_settings_new"
            text: "Shut down"
            onClicked: Quickshell.execDetached(["systemctl", "poweroff"])
        }
    }
    RowLayout {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Appearance.padding.larger
        visible: Battery.present
        spacing: 6
        MaterialIcon {
            text: Icons.battery(Battery.percentage, Battery.charging)
        }
        StyledText {
            text: `${Battery.percent}%`
            font.weight: 500
        }
    }

    Loader {
        id: keys
        active: false
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Appearance.padding.normal
        width: Math.min(root.width - 20, 980)

        sourceComponent: ScreenKeys {
            plain: true
            keyHeight: Math.round(Math.max(38, Math.min(64, width / 20)))
            onTyped: value => field.insert(field.cursorPosition, value)
            onPressed: name => {
                field.forceActiveFocus();
                const at = field.cursorPosition;
                if (name === "BackSpace")
                    field.remove(Math.max(0, at - 1), at);
                else if (name === "space")
                    field.insert(at, " ");
                else if (name === "Return")
                    root.send();
            }
            onHide: keys.active = false
        }
    }
}
