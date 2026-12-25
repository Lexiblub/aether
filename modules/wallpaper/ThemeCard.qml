import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** A theme as a small picture of itself. A click uses it. */
Rectangle {
    id: card
    required property var t             // one of Schemes.all
    readonly property bool active: Schemes.current === t.name

    width: 160
    height: 92
    radius: Appearance.rounding.normal
    color: t.surface
    border.width: active ? 3 : 1
    border.color: active ? Theme.primary : Theme.outlineVariant

    // A bar, a card and some text, as in the shell
    Rectangle {
        x: 8
        y: 8
        width: 12
        height: parent.height - 16
        radius: 6
        color: card.t.surfaceContainerHigh
        Rectangle {
            x: 3
            y: 5
            width: 6
            height: 16
            radius: 3
            color: card.t.primary
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 30
        anchors.topMargin: 10
        anchors.rightMargin: 8
        anchors.bottomMargin: 10
        spacing: 5

        StyledText {
            Layout.fillWidth: true
            text: card.t.label
            font.weight: 600
            font.pixelSize: Appearance.font.small
            color: card.t.onSurface
        }
        Row {
            spacing: 5
            Repeater {
                model: ["primary", "secondary", "tertiary", "error"]
                Rectangle {
                    required property string modelData
                    width: 18
                    height: 18
                    radius: 9
                    color: card.t[modelData]
                }
            }
        }
        Row {
            spacing: 0
            visible: !!card.t.terminal
            Repeater {
                model: (card.t.terminal ?? []).slice(1, 7)
                Rectangle {
                    required property string modelData
                    width: 20
                    height: 6
                    color: modelData
                }
            }
        }
    }
    StateLayer {
        onClicked: Schemes.set(card.t.name)
    }
}
