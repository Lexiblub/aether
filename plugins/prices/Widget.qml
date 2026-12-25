import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Item {
    id: root
    property var entry: ({})
    readonly property var main: Plugins.mains.prices ?? null

    implicitWidth: 340
    implicitHeight: list.implicitHeight

    ColumnLayout {
        id: list
        width: parent.width
        spacing: Appearance.padding.normal
        Repeater {
            model: root.main?.list.length ?? 0
            PriceRow {
                required property int index
                main: root.main
                one: root.main.list[index]
            }
        }
        StyledText {
            visible: !(root.main?.list.length > 0)
            text: root.main?.problem || (root.main?.symbols.length ? "One moment…" : "Choose what you follow in the settings")
            color: Theme.overSurfaceVariant
        }
    }
    Looks {
        main: root.main
    }
}
