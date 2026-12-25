import Quickshell
import Quickshell.Services.Pam
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.config
import qs.modules.media
import qs.services
import qs.utils
import qs.widgets

Rectangle {
    id: root

    property string screenName: ""
    property string fingerHint: ""
    signal unlocked()

    color: Theme.surface

    Loader {
        anchors.fill: parent
        active: wall.file === ""
        sourceComponent: DrawnWallpaper {
            kind: WallpaperSvc.drawingFor(root.screenName)
        }
    }

    Image {
        id: wall
        readonly property string file: WallpaperSvc.pictureFor(root.screenName)
        anchors.fill: parent
        source: file ? `file://${file.split("/").map(encodeURIComponent).join("/")}` : ""
        sourceSize: root.width > 0 ? Qt.size(root.width, root.height) : undefined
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

    // ----- how the laptop is doing -----

    RowLayout {
        visible: Config.lock.status
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Appearance.padding.larger
        spacing: Appearance.padding.large

        component Fact: RowLayout {
            property alias icon: symbol.text
            property alias text: words.text
            property color color: Theme.overSurface
            spacing: 6
            MaterialIcon {
                id: symbol
                color: parent.color
            }
            StyledText {
                id: words
                visible: text !== ""
                color: parent.color
                font.weight: 500
            }
        }

        Fact {
            visible: Notifs.count > 0
            icon: "notifications"
            text: {
                const apps = [...new Set([...Notifs.all.values].map(n => Notifs.appOf(n)).filter(a => a))];
                return `${Notifs.count} from ${apps.slice(0, 3).join(", ")}${apps.length > 3 ? " and others" : ""}`;
            }
        }
        Fact {
            visible: KeyboardLayout.list.length > 1
            icon: "keyboard"
            text: KeyboardLayout.code
            TapHandler {
                onTapped: KeyboardLayout.next()
            }
        }
        Fact {
            icon: Network.airplane ? "travel" : Network.ethernet ? "lan" : Icons.wifi(Network.strength, Network.connected)
            text: ""
        }
        Fact {
            visible: Battery.present
            icon: Icons.battery(Battery.percentage, Battery.charging)
            text: `${Battery.percent}%`
            color: Battery.low ? Theme.error : Theme.overSurface
        }
    }

    ColumnLayout {
        id: center

        // The keyboard takes the lower part of the screen
        readonly property real room: root.height - (keys.active ? keys.height + 30 : 0)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(Appearance.padding.larger, (room - height) / 2)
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

        Face {
            Layout.alignment: Qt.AlignHCenter
        }

        TextButton {
            Layout.alignment: Qt.AlignHCenter
            visible: Timers.ringing > 0
            kind: "filled"
            icon: "alarm_off"
            text: "Stop the alarm"
            onClicked: Timers.silence()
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
                    text: root.authenticating ? "more_horiz" : root.fingerHint ? "fingerprint" : "lock"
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
                    clip: true
                    onAccepted: root.tryUnlock()
                    onTextChanged: {
                        if (text)
                            root.failed = false;
                    }
                    onActiveFocusChanged: {
                        // Whatever you touch, the next key is for the password
                        if (!activeFocus)
                            Qt.callLater(() => field?.forceActiveFocus());
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_CapsLock)
                            KeyboardLayout.capsPressed();
                    }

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
            Layout.maximumWidth: 420
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            visible: text !== ""
            text: root.failed ? root.reason || "Wrong password" : KeyboardLayout.capsLock ? "Caps Lock is on" : root.fingerHint
            color: root.failed ? Theme.error : Theme.overSurfaceVariant
        }

        StyledRect {
            Layout.alignment: Qt.AlignHCenter
            visible: Config.lock.media && Players.active !== null && !keys.active
            implicitWidth: 380
            implicitHeight: player.implicitHeight + Appearance.padding.large * 2
            radius: Appearance.rounding.large
            color: Theme.alpha(Theme.surfaceContainer, 0.75)

            PlayerView {
                id: player
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Appearance.padding.large
            }
        }
    }

    // ----- keyboard and power -----

    RowLayout {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Appearance.padding.large
        visible: !keys.active
        spacing: Appearance.padding.small

        component Quit: TextButton {
            id: quit
            property string sure: ""        // asks once more: whatever is open would be gone
            property string name: ""
            property bool asked: false
            signal chosen()

            kind: asked ? "danger" : "plain"
            text: asked ? (Session.updating ? "Updates are being installed. " : "") + sure : name
            onClicked: {
                if (sure && !asked) {
                    Session.look();
                    asked = true;
                    calm.restart();
                } else {
                    asked = false;
                    chosen();
                }
            }
            Timer {
                id: calm
                interval: 4000
                onTriggered: quit.asked = false
            }
        }

        IconButton {
            icon: "keyboard_alt"
            onClicked: keys.active = true
        }
        Quit {
            visible: Config.lock.power
            icon: "dark_mode"
            name: "Sleep"
            onChosen: Session.suspend()
        }
        Quit {
            visible: Config.lock.power
            icon: "restart_alt"
            name: "Restart"
            sure: "Really restart?"
            onChosen: Session.reboot()
        }
        Quit {
            visible: Config.lock.power
            icon: "power_settings_new"
            name: "Shut down"
            sure: "Really shut down?"
            onChosen: Session.powerOff()
        }
    }

    // It types right into the field: what you touch here never leaves this window
    Loader {
        id: keys
        active: Tablet.on
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Appearance.padding.normal
        width: Math.min(root.width - 20, 980 * Config.screenKeyboard.size)

        sourceComponent: ScreenKeys {
            plain: true
            keyHeight: Math.round(Math.max(38, Math.min(64, width / 20)))
            onTyped: value => root.insert(value)
            onPressed: name => {
                field.forceActiveFocus();
                const at = field.cursorPosition;
                if (name === "BackSpace")
                    field.remove(Math.max(0, at - 1), at);
                else if (name === "Delete")
                    field.remove(at, Math.min(field.length, at + 1));
                else if (name === "Left" || name === "Right")
                    field.cursorPosition = Math.max(0, Math.min(field.length, at + (name === "Left" ? -1 : 1)));
                else if (name === "space")
                    root.insert(" ");
                else if (name === "Return")
                    root.tryUnlock();
            }
            onHide: keys.active = false
        }
    }

    function insert(text: string): void {
        if (authenticating)
            return;
        field.forceActiveFocus();
        field.insert(field.cursorPosition, text);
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

    Component.onCompleted: {
        field.forceActiveFocus();
        KeyboardLayout.refresh();
    }
}
