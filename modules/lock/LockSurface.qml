import Quickshell
import Quickshell.Services.Pam
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Rectangle {
    id: root

    property string screenName: ""
    signal unlocked()

    color: Theme.surface

    Image {
        id: wall
        anchors.fill: parent
        source: WallpaperSvc.current ? "file://" + WallpaperSvc.current : ""
        fillMode: Image.PreserveAspectCrop
        visible: !Config.lock.blurWallpaper
    }

    MultiEffect {
        anchors.fill: parent
        visible: Config.lock.blurWallpaper && wall.status === Image.Ready
        source: wall
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.surface, 0.45)
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Appearance.padding.larger

        StyledText {
            visible: Config.lock.showClock
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(clock.date, Config.bar.clock24h ? "HH:mm" : "hh:mm AP")
            font.pixelSize: 88
            font.weight: 700
            color: Theme.overSurface
        }

        StyledText {
            visible: Config.lock.showClock
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -Appearance.padding.larger
            text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
            font.pixelSize: Appearance.font.large
            color: Theme.overSurfaceVariant
        }

        // Password pill
        StyledRect {
            id: pill

            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Appearance.padding.larger
            implicitWidth: 340
            implicitHeight: 56
            radius: Appearance.rounding.full
            color: Theme.alpha(Theme.surfaceContainerHigh, 0.9)
            border.width: 2
            border.color: root.failed ? Theme.error : (field.activeFocus ? Theme.primary : "transparent")

            // shake on failure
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
                    text: root.authenticating ? "more_horiz" : "lock"
                    color: Theme.primary
                }

                TextInput {
                    id: field
                    Layout.fillWidth: true
                    enabled: !root.authenticating
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    color: Theme.overSurface
                    font.family: Appearance.font.family
                    font.pixelSize: Appearance.font.large
                    focus: true
                    onAccepted: root.tryUnlock()

                    StyledText {
                        visible: !field.text && !root.authenticating
                        text: "Password"
                        color: Theme.overSurfaceVariant
                    }
                }

                IconButton {
                    icon: "arrow_forward"
                    enabled: !root.authenticating && field.text.length > 0
                    onClicked: root.tryUnlock()
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            visible: root.failed
            text: root.reason || "Wrong password"
            color: Theme.error
        }
    }

    property bool authenticating: false
    property bool failed: false
    property string reason: ""      // if the system gives one

    function tryUnlock(): void {
        if (authenticating || field.text.length === 0)
            return;
        failed = false;
        reason = "";
        authenticating = true;
        pam.start();
    }

    PamContext {
        id: pam

        config: "login"

        onResponseRequiredChanged: {
            if (responseRequired) {
                respond(field.text);
            }
        }

        // After three wrong passwords, Arch refuses the right one too, for ten minutes.
        // Then it says so here.
        onPamMessage: {
            if (!responseRequired)
                root.reason += `${message} `;
        }

        onCompleted: result => {
            root.authenticating = false;
            field.text = "";
            if (result === PamResult.Success) {
                root.unlocked();
            } else {
                root.failed = true;
                shake.start();
                field.forceActiveFocus();
            }
        }
    }

    Component.onCompleted: field.forceActiveFocus()
}
