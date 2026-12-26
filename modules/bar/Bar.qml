import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Variants {
    model: [...Quickshell.screens].filter((s, i, all) => !Config.bar.screens.length || Config.bar.screens.includes(s.name)
        || !all.some(o => Config.bar.screens.includes(o.name)))

    PanelWindow {
        id: win

        required property var modelData
        readonly property string pos: Config.bar.position
        readonly property bool vertical: pos === "left" || pos === "right"
        readonly property int gap: Config.bar.floating || Config.bar.islands ? Appearance.padding.small : 0

        // Out of the way until the pointer touches the edge of the screen
        readonly property bool hiding: Config.bar.hide === "always" || Modes.focus
        readonly property bool wanted: !hiding || hover.hovered || Visibilities.along >= 0
        property bool open: true

        onWantedChanged: {
            if (wanted)
                open = true;
            else
                patience.restart();
        }
        Component.onCompleted: open = wanted

        screen: modelData
        color: "transparent"
        WlrLayershell.namespace: "aether-bar"
        exclusiveZone: hiding ? 0 : Config.bar.size + gap
        anchors {
            left: pos !== "right"
            right: pos !== "left"
            top: pos !== "bottom"
            bottom: pos !== "top"
        }
        implicitWidth: vertical ? Config.bar.size + gap : 0
        implicitHeight: vertical ? 0 : Config.bar.size + gap
        mask: Region {
            item: win.open ? null : edge
            Region {
                item: win.open && !Config.bar.islands ? card : null
            }
            Region {
                item: win.open && Config.bar.islands ? start : null
            }
            Region {
                item: win.open && Config.bar.islands ? center : null
            }
            Region {
                item: win.open && Config.bar.islands ? end : null
            }
        }

        Timer {
            id: patience
            interval: 400
            onTriggered: win.open = win.wanted
        }

        HoverHandler {
            id: hover
        }

        IdleInhibitor {
            window: win
            enabled: Idle.keepAwake
        }

        Item {
            // All that is left of a hidden bar: a line that notices the pointer
            id: edge
            width: win.vertical ? 2 : parent.width
            height: win.vertical ? parent.height : 2
            anchors.right: win.pos === "right" ? parent.right : undefined
            anchors.bottom: win.pos === "bottom" ? parent.bottom : undefined
        }

        StyledRect {
            id: card

            property real away: win.open ? 0 : Config.bar.size + win.gap
            Behavior on away {
                Anim {}
            }

            x: win.pos === "left" ? win.gap - away : win.pos === "right" ? away : win.gap
            y: win.pos === "top" ? win.gap - away : win.pos === "bottom" ? away : win.gap
            width: win.vertical ? Config.bar.size : parent.width - win.gap * 2
            height: win.vertical ? parent.height - win.gap * 2 : Config.bar.size
            visible: away < Config.bar.size + win.gap
            color: Config.bar.islands ? "transparent" : Theme.panel(Theme.surface)
            radius: Config.bar.floating ? Appearance.rounding.large : 0

            BarSection {
                id: start
                names: BarModules.of("start")
                vertical: win.vertical
                x: win.vertical ? (parent.width - width) / 2 : 0
                y: win.vertical ? 0 : (parent.height - height) / 2
            }

            BarSection {
                id: center
                names: BarModules.of("center")
                vertical: win.vertical
                // In the middle of the screen, unless the others need the room
                readonly property real room: win.vertical ? parent.height : parent.width
                readonly property real first: win.vertical ? start.height : start.width
                readonly property real last: win.vertical ? end.height : end.width
                readonly property real size: win.vertical ? height : width
                readonly property real at: Math.max(first, Math.min(room - last - size, (room - size) / 2))
                x: win.vertical ? (parent.width - width) / 2 : at
                y: win.vertical ? at : (parent.height - height) / 2
                limit: room - first - last
            }

            BarSection {
                id: end
                names: BarModules.of("end")
                vertical: win.vertical
                x: win.vertical ? (parent.width - width) / 2 : parent.width - width
                y: win.vertical ? parent.height - height : (parent.height - height) / 2
                room: win.vertical ? parent.height - start.height : parent.width - start.width
            }
        }
    }
}
