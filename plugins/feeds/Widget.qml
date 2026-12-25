import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The newest headlines. */
ColumnLayout {
    id: root
    property var entry: ({})
    readonly property var main: Plugins.mains.feeds

    spacing: Appearance.padding.small

    StyledText {
        text: "News"
        font.weight: 600
        color: Theme.primary
    }
    Repeater {
        model: root.main?.items.slice(0, 6) ?? []

        Item {
            id: row
            required property var modelData
            implicitWidth: 320
            implicitHeight: texts.implicitHeight + 4

            StateLayer {
                radius: Appearance.rounding.small
                onClicked: root.main.open(row.modelData)
            }
            ColumnLayout {
                id: texts
                width: parent.width
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.title
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
                StyledText {
                    text: row.modelData.feed
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }
    }
}
