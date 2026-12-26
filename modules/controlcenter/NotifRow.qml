import QtQuick
import qs.config
import qs.modules.notifications
import qs.services
import qs.widgets

/** One notification in the control center. */
StyledRect {
    id: root

    property var notif

    implicitHeight: body.implicitHeight + Appearance.padding.small * 2
    radius: Appearance.rounding.normal
    color: "transparent"
    transform: Translate {
        x: drag.active ? drag.activeTranslation.x : 0
    }

    DragHandler {
        id: drag
        target: null
        yAxis.enabled: false
        onActiveChanged: {
            if (!active && Math.abs(activeTranslation.x) > root.width * 0.3)
                root.notif?.dismiss();
        }
    }

    StateLayer {
        buttons: Qt.LeftButton | Qt.MiddleButton
        onClicked: {
            Visibilities.close("controlcenter");
            Notifs.open(root.notif);
        }
        onMiddleClicked: root.notif?.dismiss()
    }

    NotificationBody {
        id: body
        anchors.fill: parent
        anchors.margins: Appearance.padding.small
        notif: root.notif
        showApp: false
        lines: 6
    }
}
