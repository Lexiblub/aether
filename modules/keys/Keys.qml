import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets
import "../../utils/Fuzzy.js" as Fuzzy

/** Every key that does something right now: Aether's, and the ones from your own config. */
Panel {
    id: win

    name: "keys"
    implicitWidth: Math.min(1100, (screen?.width ?? 1200) * 0.92)
    implicitHeight: Math.min(720, (screen?.height ?? 800) * 0.86)
    padding: Appearance.padding.larger

    property list<var> binds: []
    readonly property list<var> shown: field.text ? Fuzzy.filter(field.text, binds, b => [b.what, b.keys], 200) : binds

    onVisibleChanged: {
        if (visible)
            opened();
    }
    Component.onCompleted: {
        if (visible)
            opened();
    }

    function opened(): void {
        field.text = "";
        field.forceActiveFocus();
        Hypr.json("binds", list => {
            const mine = [], yours = [];
            for (const b of list) {
                if (b.submap || b.release)
                    continue;
                const aether = b.description.startsWith("Aether: ");
                const entry = { keys: KeyNames.pretty(b), what: aether ? b.description.slice(8) : b.description || KeyNames.what(b.dispatcher), mine: aether };
                const same = yours.find(y => !aether && !b.description && y.what === entry.what && y.keys.replace(/[^+ ]+$/, "") === entry.keys.replace(/[^+ ]+$/, ""));
                if (same)
                    same.keys = `${same.keys.replace(/ …  .*$/, "")} …  ${entry.keys.split(" + ").pop()}`;
                else
                    (aether ? mine : yours).push(entry);
            }
            binds = [...mine, ...yours];
        });
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Appearance.padding.large

        RowLayout {
            spacing: Appearance.padding.large

            StyledText {
                text: "Keys"
                font.pixelSize: Appearance.font.larger
                font.weight: 700
            }
            StyledTextField {
                id: field
                Layout.fillWidth: true
                placeholderText: "Search"
                Keys.onEscapePressed: Visibilities.close("keys")
            }
            TextButton {
                text: "Change them"
                icon: "edit"
                onClicked: Visibilities.open("settings", "shortcuts")
            }
        }

        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 330)))
            cellHeight: 34
            flow: GridView.FlowLeftToRight
            model: win.shown

            delegate: RowLayout {
                id: row
                required property var modelData

                width: grid.cellWidth - Appearance.padding.large
                height: grid.cellHeight
                spacing: Appearance.padding.normal

                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.what
                    font.pixelSize: Appearance.font.small
                    color: row.modelData.mine ? Theme.overSurface : Theme.overSurfaceVariant
                }

                StyledRect {
                    implicitWidth: keysText.implicitWidth + Appearance.padding.normal * 2
                    implicitHeight: 24
                    radius: Appearance.rounding.small
                    color: Theme.surfaceContainerHighest

                    StyledText {
                        id: keysText
                        anchors.centerIn: parent
                        text: row.modelData.keys
                        font.family: Appearance.font.mono
                        font.pixelSize: Appearance.font.small
                    }
                }
            }
        }
    }
}
