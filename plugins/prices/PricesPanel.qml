import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

Panel {
    id: win
    required property var main

    name: "prices"
    implicitWidth: 420
    Component.onCompleted: main.look()

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: "Prices"
                font.pixelSize: Appearance.font.large
                font.weight: 600
            }
            IconButton {
                icon: "tune"
                onClicked: Plugins.settings("prices")
                Hint { text: "Choose what you follow" }
            }
        }
        Repeater {
            model: win.main.list.length
            PriceRow {
                required property int index
                main: win.main
                one: win.main.list[index]
                TapHandler {
                    onTapped: Apps.openWith(`https://finance.yahoo.com/quote/${encodeURIComponent(parent.one.symbol)}`)
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            text: win.main.problem || (win.main.list.length ? `Compared with the end of the day before  ·  ${When.ago(win.main.last)}` : "One moment…")
            wrapMode: Text.Wrap
            color: win.main.problem ? Theme.error : Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}
