import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import qs.modules.media

Item {
    property var entry: ({})
    implicitWidth: 320
    implicitHeight: Players.active ? player.implicitHeight : none.implicitHeight

    PlayerView {
        id: player
        width: parent.width
        visible: Players.active !== null
    }
    StyledText {
        id: none
        visible: Players.active === null
        text: "Nothing plays right now"
        color: Theme.overSurfaceVariant
    }
}
