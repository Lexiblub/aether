import QtQuick
import qs.services
import qs.widgets

/** One piece of the bar. The bar loads it by its file name, see services/BarModules.qml. */
Item {
    id: root

    property bool vertical: true        // the bar is on the left or right edge
    property string name: ""            // which module it is
    property bool shown: true           // false: has nothing to say right now, takes no room
    property alias hint: hint.text

    signal scrolled(int by)             // 1 = up, -1 = down

    implicitWidth: children.length ? childrenRect.width : 0
    implicitHeight: children.length ? childrenRect.height : 0

    /** Opens a panel next to this piece of the bar. */
    function openPanel(panel: string, what: string): void {
        Visibilities.toggleFrom(root, panel, what);
    }

    Hint {
        id: hint
    }

    WheelHandler {
        property real turned: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            turned += event.angleDelta.y || event.angleDelta.x;
            if (Math.abs(turned) < 90)
                return;
            root.scrolled(turned > 0 ? 1 : -1);
            turned = 0;
        }
    }
}
