import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Every window shows a letter. Press it to go there, or with Shift to swap places with it. */
Variants {
    id: all

    // Those in sight from left to right, then the others. So a window keeps its letter for a while
    readonly property var seen: [...Quickshell.screens].map(s => Windows.inSight(s)).reduce((a, b) => a.concat(b), [])
    readonly property var list: {
        const near = seen.map(p => p.window).sort((a, b) => a.x - b.x || a.y - b.y);
        const far = Windows.clients.filter(w => !near.includes(w)).sort((a, b) => a.workspaceId - b.workspaceId || a.x - b.x || a.y - b.y);
        return [...near, ...far].slice(0, Hints.easy.length);
    }
    readonly property var others: list.filter(w => !seen.some(p => p.window === w))

    function letterOf(address: string): string {
        return Hints.easy[list.findIndex(w => w.address === address)] ?? "";
    }

    function press(event): void {
        const letter = Hints.letter(event);     // nothing for Shift alone
        const window = letter ? list[Hints.easy.indexOf(letter)] : null;
        if (event.key === Qt.Key_Escape || !window && event.text) {
            Hints.mode = "";
        } else if (window) {
            Hints.mode = "";
            if (event.modifiers & Qt.ShiftModifier)
                Windows.act(Windows.active() || Windows.last, "swap", { target: `address:${window.address}` });
            // You stay here, also if it was somewhere else
            if (!(event.modifiers & Qt.ShiftModifier) || !seen.some(p => p.window === window))
                Windows.focus(window.address);
        }
    }

    Component.onCompleted: Windows.refresh(null)

    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData
        readonly property bool main: modelData === Windows.screen || Quickshell.screens.length === 1
        readonly property var windows: Windows.inSight(modelData)

        /** A place of the window that no other one covers. */
        function spot(place): point {
            const upper = windows.filter(o => o.above > place.above);
            for (const [x, y] of [[0.5, 0.5], [0.25, 0.5], [0.75, 0.5], [0.5, 0.2], [0.5, 0.8], [0.15, 0.15], [0.85, 0.15], [0.15, 0.85], [0.85, 0.85]]) {
                const at = Qt.point(place.x + place.w * x, place.y + place.h * y);
                if (!upper.some(o => at.x > o.x - 34 && at.x < o.x + o.w + 34 && at.y > o.y - 34 && at.y < o.y + o.h + 34))
                    return at;
            }
            return Qt.point(place.x + place.w / 2, place.y + place.h / 2);
        }

        screen: modelData
        color: Theme.alpha(Theme.surface, 0.35)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-draw"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { left: true; right: true; top: true; bottom: true }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: Hints.mode = ""
        }

        Item {
            focus: true
            Keys.onPressed: event => {
                event.accepted = true;
                all.press(event);
            }
        }

        component Letter: StyledRect {
            property string letter
            property int size: 60

            width: size
            height: size
            radius: size * 0.3
            color: Theme.primary

            StyledText {
                anchors.centerIn: parent
                text: parent.letter.toUpperCase()
                font.pixelSize: parent.size * 0.55
                font.weight: 700
                color: Theme.overPrimary
            }
        }

        Repeater {
            model: win.windows

            Letter {
                required property var modelData
                readonly property point at: win.spot(modelData)

                visible: modelData.window.address !== Windows.last && letter !== ""
                letter: all.letterOf(modelData.window.address)
                x: at.x - width / 2
                y: at.y - height / 2
            }
        }

        // Those that are somewhere else
        StyledRect {
            visible: win.main && all.others.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Appearance.padding.large * 2
            width: row.width + Appearance.padding.large * 2
            height: row.height + Appearance.padding.normal * 2
            color: Theme.panel(Theme.surface)
            border.width: 1
            border.color: Theme.outlineVariant

            GridLayout {
                id: row
                anchors.centerIn: parent
                columns: Math.max(1, Math.floor(win.width * 0.8 / 280))
                columnSpacing: Appearance.padding.large
                rowSpacing: Appearance.padding.small

                Repeater {
                    model: all.others

                    RowLayout {
                        id: one
                        required property var modelData
                        spacing: Appearance.padding.small

                        Letter {
                            Layout.preferredWidth: size
                            Layout.preferredHeight: size
                            size: 28
                            letter: all.letterOf(one.modelData.address)
                        }
                        AppIcon {
                            name: Windows.icon(one.modelData.app)
                        }
                        StyledText {
                            Layout.maximumWidth: 180
                            text: one.modelData.title || one.modelData.app
                            elide: Text.ElideRight
                        }
                        StyledText {
                            text: one.modelData.minimized ? "put away" : one.modelData.workspace.replace("special:", "")
                            color: Theme.overSurfaceVariant
                            font.pixelSize: Appearance.font.small
                        }
                    }
                }
            }
        }

        StyledText {
            visible: win.main && Windows.clients.length === 0
            anchors.centerIn: parent
            text: "No windows are open"
            font.pixelSize: Appearance.font.large
        }
    }
}
