pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import qs.config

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

    /**
     * What a notification says, for Text.StyledText. Apps may use a little formatting.
     * Other tags show as they are; <img> would load a picture from the web.
     */
    function body(n): string {
        return (n?.body ?? "").replace(/<(?!\/?(b|i|u|a|br)\b)/gi, "&lt;").replace(/\n/g, "<br>");
    }

    function dismissById(id: int): void {
        all.values.find(n => n.id === id)?.dismiss();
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
            // Critical ones, such as an empty battery, always show
            if (!root.dnd || n.urgency === NotificationUrgency.Critical) {
                root.popups = [...root.popups, n].slice(-Config.notifs.maxVisible);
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
