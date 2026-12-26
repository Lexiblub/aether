import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

FloatingWindow {
    id: win

    title: "Aether Settings"
    implicitWidth: 1100
    implicitHeight: 720
    color: Theme.surface
    visible: true
    onVisibleChanged: {
        if (!visible)
            Visibilities.close("settings");
    }

    readonly property var pages: SettingsIndex.pages.filter(p => !p.when || p.when())
    // "power" or "power/Lock the screen": a page, and an option on it
    readonly property list<string> wanted: Visibilities.settingsPage.split("/")
    readonly property var page: pages.find(p => p.id === wanted[0]) ?? pages[0]
    readonly property var found: search.typed ? SettingsIndex.search(search.typed) : []

    onWantedChanged: Qt.callLater(showOption)

    /** Scrolls to the option that was asked for, and makes it stand out for a moment. */
    function showOption(): void {
        const label = wanted.slice(1).join("/");
        area.contentY = 0;
        if (!label || !pageLoader.item)
            return;
        const look = item => {
            if (item.label === label && item.visible)
                return item;
            for (const child of item.children) {
                const hit = look(child);
                if (hit)
                    return hit;
            }
            return null;
        };
        const option = look(pageLoader.item);
        if (!option)
            return;
        const y = option.mapToItem(area.contentItem, 0, 0).y;
        area.contentY = Math.max(0, Math.min(area.contentHeight - area.height, y - area.height / 3));
        mark.y = y - Appearance.padding.small;
        mark.height = option.height + Appearance.padding.small * 2;
        flash.restart();
    }

    Shortcut {
        sequences: [StandardKey.Find]
        onActivated: search.forceActiveFocus()
    }
    Shortcut {
        sequence: "Escape"
        onActivated: search.text ? search.clear() : Visibilities.close("settings")
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ----- nav sidebar -----
        Rectangle {
            Layout.fillHeight: true
            implicitWidth: 250
            color: Theme.surfaceContainerLow

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Appearance.padding.large
                anchors.bottomMargin: 0
                spacing: Appearance.padding.normal

                StyledTextField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Search settings"
                    onAccepted: {
                        catchUp();
                        win.found[0]?.run();
                    }
                }

                ListView {
                    id: nav

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 2
                    bottomMargin: Appearance.padding.large
                    boundsBehavior: Flickable.StopAtBounds
                    model: search.typed ? win.found : win.pages
                    ScrollBar.vertical: ScrollBar {}

                    delegate: Column {
                        id: entry

                        required property var modelData
                        required property int index

                        width: nav.width

                        StyledText {
                            visible: !search.typed && !!entry.modelData.group
                            leftPadding: Appearance.padding.large
                            topPadding: entry.index ? Appearance.padding.large : 0
                            bottomPadding: Appearance.padding.small
                            text: entry.modelData.group ?? ""
                            font.pixelSize: Appearance.font.small
                            font.weight: 600
                            color: Theme.primary
                        }
                        NavItem {
                            width: nav.width
                            modelData: entry.modelData
                        }
                    }

                    component NavItem: StyledRect {
                        id: navItem

                        property var modelData
                        readonly property bool active: !search.typed && win.page.id === modelData.id

                        height: search.typed ? 52 : 38
                        radius: Appearance.rounding.full
                        color: active ? Theme.primaryContainer : "transparent"

                        StateLayer {
                            onClicked: search.typed ? navItem.modelData.run() : Visibilities.settingsPage = navItem.modelData.id
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Appearance.padding.large
                            anchors.rightMargin: Appearance.padding.normal
                            spacing: Appearance.padding.normal

                            MaterialIcon {
                                text: navItem.modelData.icon ?? navItem.modelData.symbol
                                fill: navItem.active ? 1 : 0
                                font.pixelSize: Appearance.font.large
                                color: navItem.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: navItem.modelData.label ?? navItem.modelData.name
                                    font.weight: navItem.active ? 600 : 400
                                    color: navItem.active ? Theme.overPrimaryContainer : Theme.overSurface
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    visible: !!search.typed
                                    text: navItem.modelData.page?.label ?? ""
                                    font.pixelSize: Appearance.font.small
                                    color: Theme.overSurfaceVariant
                                }
                            }
                        }
                    }
                }
            }
        }

        // ----- page area -----
        Flickable {
            id: area

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: pageLoader.y + (pageLoader.item?.implicitHeight ?? 0) + Appearance.padding.larger
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            StyledText {
                id: title
                x: Appearance.padding.larger
                y: Appearance.padding.larger
                text: win.page.label
                font.pixelSize: Appearance.font.huge * 0.8
                font.weight: 700
            }

            Rectangle {
                id: mark
                x: Appearance.padding.large
                width: parent.width - Appearance.padding.large * 2
                radius: Appearance.rounding.normal
                color: Theme.primaryContainer
                opacity: 0

                SequentialAnimation {
                    id: flash
                    NumberAnimation { target: mark; property: "opacity"; to: 1; duration: Appearance.anim.normal }
                    PauseAnimation { duration: 1200 }
                    NumberAnimation { target: mark; property: "opacity"; to: 0; duration: Appearance.anim.slow }
                }
            }

            // Only the page you look at is loaded
            Loader {
                id: pageLoader
                x: Appearance.padding.larger
                y: title.y + title.height + Appearance.padding.large
                z: -1
                width: Math.min(area.width - Appearance.padding.larger * 2, 760)
                source: win.page.file
                onLoaded: Qt.callLater(win.showOption)
            }
        }
    }
}
