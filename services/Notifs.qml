pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root

    property bool dnd: false
    property list<var> popups: []   // notifications currently shown as popups
    readonly property var all: server.trackedNotifications
    readonly property int count: all.values.length

    signal popupAdded()

    function toggleDnd(): void {
        dnd = !dnd;
        if (dnd)
            popups = [];
    }

    function removePopup(n): void {
        popups = popups.filter(p => p !== n);
    }

    function clearAll(): void {
        for (const n of [...all.values])
            n.dismiss();
        popups = [];
    }

    NotificationServer {
        id: server

        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            if (!root.dnd) {
                root.popups = [...root.popups, n].slice(-8);
                root.popupAdded();
            }
        }
    }

    // Drop popups whose notification got dismissed elsewhere
    Connections {
        target: server.trackedNotifications

        function onValuesChanged(): void {
            root.popups = root.popups.filter(p => server.trackedNotifications.values.includes(p));
        }
    }
}
