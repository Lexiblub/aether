import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/Fuzzy.js" as Fuzzy

/** All apps as large icons, for a finger as much as for a mouse or the keyboard. */
PanelWindow {
    id: win

    // Categories of the desktop entries, in the words of a person
    readonly property var kinds: [
        { name: "All", icon: "apps", has: [] },
        { name: "Internet", icon: "language", has: ["Network", "WebBrowser", "Email", "InstantMessaging", "Chat"] },
        { name: "Office", icon: "description", has: ["Office", "TextEditor"] },
        { name: "Pictures", icon: "image", has: ["Graphics", "Photography"] },
        { name: "Sound and video", icon: "movie", has: ["AudioVideo", "Audio", "Video", "Player", "Music"] },
        { name: "Games", icon: "stadia_controller", has: ["Game"] },
        { name: "Learning", icon: "school", has: ["Education", "Science"] },
        { name: "Development", icon: "code", has: ["Development", "IDE"] },
        { name: "System", icon: "settings", has: ["System", "Settings", "Utility", "TerminalEmulator"] }
    ]
    property int kind: 0
    onKindChanged: toStart()

    readonly property var apps: {
        if (field.typed) {
            const found = Fuzzy.rank(field.typed, Apps.all, a => [a.name, a.genericName, a.keywords.join(" ")], 3);
            return found.filter(r => r.score > found[0].score * 0.5).map(r => r.item);
        }
        const wanted = kinds[kind].has;
        return Apps.byUse(Apps.all.filter(a => !wanted.length || a.categories.some(c => wanted.includes(c))), false);
    }

    function start(app): void {
        if (!app)
            return;
        Visibilities.close("apps");
        Apps.launch(app, null);
    }

    // What starts something from the menu closes the grid, too
    function menuFor(app): var {
        return Apps.menuFor(app).map(e => e.stay ? e : Object.assign({}, e, {
            run: () => {
                Visibilities.close("apps");
                e.run();
            }
        }));
    }

    function opened(): void {
        field.clear();
        field.catchUp();
        kind = 0;
        toStart();
        field.forceActiveFocus();
    }

    function toStart(): void {
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
    }

    screen: Windows.screen
    visible: Visibilities.current === "apps"
    onVisibleChanged: {
        if (visible)
            opened();
    }
    Component.onCompleted: {
        if (visible)
            opened();
    }

    color: Theme.alpha(Theme.surface, Math.min(0.94, Config.appearance.panelOpacity + 0.05))
    WlrLayershell.namespace: "aether-apps"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Normal
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Visibilities.close("apps")
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.padding.larger
        anchors.bottomMargin: Appearance.padding.larger + ScreenKeyboard.height
        spacing: Appearance.padding.large

        StyledTextField {
            id: field
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(460, win.width * 0.8)
            placeholderText: "Search the apps"
            onTextChanged: win.toStart()
            onAccepted: {
                catchUp();
                win.start(win.apps[grid.currentIndex]);
            }
            Keys.onEscapePressed: Visibilities.close("apps")
            Keys.onDownPressed: {
                catchUp();
                grid.moveCurrentIndexDown();
            }
            Keys.onUpPressed: grid.moveCurrentIndexUp()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                    win.kind = (win.kind + (event.key === Qt.Key_Tab ? 1 : win.kinds.length - 1)) % win.kinds.length;
                    event.accepted = true;
                } else if (event.key === Qt.Key_Right && cursorPosition === length) {
                    catchUp();
                    grid.moveCurrentIndexRight();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Left && (cursorPosition === 0 || grid.currentIndex > 0)) {
                    grid.moveCurrentIndexLeft();
                    event.accepted = true;
                }
            }
        }

        Flow {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: win.width * 0.9
            visible: field.text === ""
            spacing: Appearance.padding.small

            Repeater {
                model: win.kinds
                TextButton {
                    required property var modelData
                    required property int index
                    kind: win.kind === index ? "tonal" : "plain"
                    icon: modelData.icon
                    text: modelData.name
                    visible: !modelData.has.length || Apps.all.some(a => a.categories.some(c => modelData.has.includes(c)))
                    onClicked: win.kind = index
                }
            }
        }

        GridView {
            id: grid

            readonly property int columns: Math.max(3, Math.floor(parent.width * 0.94 / 136))

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: columns * cellWidth
            Layout.fillHeight: true
            cellWidth: 136
            cellHeight: 128
            clip: true
            model: Rows {
                of: win.apps
            }
            reuseItems: true
            boundsBehavior: Flickable.DragOverBounds
            ScrollBar.vertical: ScrollBar {}

            delegate: Item {
                id: cell

                required property int index
                readonly property var app: win.apps[index] ?? ({ name: "", icon: "" })

                width: grid.cellWidth
                height: grid.cellHeight

                StyledRect {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: Appearance.rounding.large
                    color: Theme.alpha(Theme.primaryContainer, cell.GridView.isCurrentItem ? 0.55 : touch.containsMouse ? 0.3 : 0)
                }
                AppIcon {
                    id: icon
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 14
                    size: 58
                    name: cell.app.icon
                    symbol: "apps"
                    scale: touch.pressed ? 0.9 : 1
                    Behavior on scale {
                        Anim {}
                    }
                }
                StyledText {
                    anchors.top: icon.bottom
                    anchors.topMargin: 8
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    text: cell.app.name
                    font.pixelSize: Appearance.font.small
                }
                PressArea {
                    id: touch
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onUsed: button => button === Qt.RightButton ? menu.open(cell, win.menuFor(cell.app)) : win.start(cell.app)
                }
            }
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: win.apps.length === 0
        text: "No app has this name"
        color: Theme.overSurfaceVariant
    }

    ContextMenu {
        id: menu
        side: Edges.Bottom
    }
}
