import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** One of the three parts of the bar. */
StyledRect {
    id: root

    property var names: []
    property bool vertical: true
    property real limit: -1             // the room there is for it, -1 = enough
    property real room: -1              // the same, but what does not fit is left out, the first ones first

    // The keyboard on the screen makes the bar short, and so does a small screen
    readonly property var tooMuch: {
        const out = {};
        let free = room - Appearance.padding.small;
        for (let i = slots.count - 1; room >= 0 && i >= 0; i--) {
            const slot = slots.itemAt(i);
            const size = slot?.item?.shown ? (vertical ? slot.implicitHeight : slot.implicitWidth) + Appearance.padding.small : 0;
            if (size > free)
                out[slot.modelData] = true;
            else
                free -= size;
        }
        return out;
    }

    readonly property bool empty: (vertical ? grid.implicitHeight : grid.implicitWidth) <= 0

    visible: !empty
    width: vertical ? Config.bar.size : Math.min(grid.implicitWidth + Appearance.padding.small * 2, limit < 0 ? 100000 : limit)
    height: vertical ? Math.min(grid.implicitHeight + Appearance.padding.small * 2, limit < 0 ? 100000 : limit) : Config.bar.size
    clip: limit >= 0
    radius: Appearance.rounding.normal
    color: Config.bar.islands ? Theme.panel(Theme.surface) : "transparent"

    GridLayout {
        id: grid
        anchors.centerIn: parent
        columns: root.vertical ? 1 : -1
        rows: root.vertical ? -1 : 1
        columnSpacing: Appearance.padding.small
        rowSpacing: Appearance.padding.small

        Repeater {
            id: slots
            // The others stay as they are when one comes or goes
            model: ScriptModel {
                values: root.names.map((id, i) => id === "space" ? `space:${i}` : id)
            }

            Loader {
                id: slot

                required property string modelData
                readonly property var module: BarModules.find(modelData.split(":")[0] === "space" ? "space" : modelData)

                Layout.alignment: Qt.AlignCenter
                visible: (item?.shown ?? false) && !root.tooMuch[modelData]
                source: module ? Qt.resolvedUrl(module.file) : ""
                onLoaded: {
                    item.name = modelData;
                    item.vertical = Qt.binding(() => root.vertical);
                }
            }
        }
    }
}
