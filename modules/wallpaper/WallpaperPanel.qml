import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** Pictures from your folder, or from the web if you allow it, and the colors of everything. */
Panel {
    id: win

    name: "wallpaper"
    implicitWidth: Math.min(1000, (screen?.width ?? 1200) * 0.92)
    implicitHeight: Math.min(680, (screen?.height ?? 800) * 0.88)

    property string tab: Visibilities.arg || "pictures"     // pictures | themes | web
    property string target: ""                              // a screen, "" = all of them
    property string part: ""                                // a folder in the folder
    property int page: 1

    readonly property var parts: [...new Set(WallpaperSvc.all.map(p => p.slice(WallpaperSvc.folder.length + 1)).filter(p => p.includes("/")).map(p => p.split("/")[0]))].sort()
    readonly property var pictures: {
        const words = field.text.toLowerCase().split(/\s+/).filter(w => w);
        return WallpaperSvc.all.filter(p => {
            const short_ = p.slice(WallpaperSvc.folder.length + 1).toLowerCase();
            return (!part || short_.startsWith(`${part.toLowerCase()}/`)) && words.every(w => short_.includes(w));
        });
    }

    Component.onCompleted: {
        WallpaperSvc.look();
        Schemes.look();
        field.forceActiveFocus();
    }

    function choose(path: string): void {
        WallpaperSvc.set(path, target);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            Repeater {
                model: [{ id: "pictures", name: "Pictures", icon: "wallpaper" }, { id: "themes", name: "Colors", icon: "palette" }, ...(Config.wallpaper.online ? [{ id: "web", name: "From the web", icon: "public" }] : [])]

                TextButton {
                    required property var modelData
                    kind: win.tab === modelData.id ? "tonal" : "plain"
                    icon: modelData.icon
                    text: modelData.name
                    onClicked: win.tab = modelData.id
                }
            }
            StyledTextField {
                id: field
                Layout.fillWidth: true
                placeholderText: win.tab === "web" ? "Search on Wallhaven, for example mountains" : "Search"
                onAccepted: {
                    if (win.tab === "web") {
                        win.page = 1;
                        WallpaperSvc.searchWallhaven(text, 1);
                    } else if (win.tab === "pictures" && grid.currentIndex >= 0) {
                        win.choose(win.pictures[grid.currentIndex]);
                    }
                }
                Keys.onEscapePressed: Visibilities.close("wallpaper")
                Keys.onDownPressed: grid.moveCurrentIndexDown()
                Keys.onUpPressed: grid.moveCurrentIndexUp()
                Keys.onPressed: event => {
                    if (text || win.tab !== "pictures")
                        return;
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
                        event.key === Qt.Key_Left ? grid.moveCurrentIndexLeft() : grid.moveCurrentIndexRight();
                        event.accepted = true;
                    }
                }
            }
            IconButton {
                icon: "shuffle"
                onClicked: WallpaperSvc.random()
                Hint {
                    text: "Any other picture"
                }
            }
            IconButton {
                icon: Theme.isDark ? "light_mode" : "dark_mode"
                onClicked: Schemes.toggleDark()
                Hint {
                    text: Theme.isDark ? "Light colors" : "Dark colors"
                }
            }
            IconButton {
                icon: "settings"
                onClicked: Visibilities.open("settings", "wallpaper")
            }
        }

        // ----- for which screen, from which folder -----
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            visible: win.tab === "pictures" && (Quickshell.screens.length > 1 || win.parts.length > 0)

            Repeater {
                model: Quickshell.screens.length > 1 ? ["", ...[...Quickshell.screens].map(s => s.name)] : []
                TextButton {
                    required property string modelData
                    implicitHeight: 30
                    icon: "monitor"
                    kind: win.target === modelData ? "tonal" : "plain"
                    text: modelData || "All screens"
                    onClicked: win.target = modelData
                }
            }
            Repeater {
                model: win.parts.length ? ["", ...win.parts] : []
                TextButton {
                    required property string modelData
                    implicitHeight: 30
                    icon: "folder"
                    kind: win.part === modelData ? "tonal" : "plain"
                    text: modelData || "All folders"
                    onClicked: win.part = modelData
                }
            }
        }

        // ----- pictures -----
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: win.tab === "pictures"
            clip: true
            cellWidth: width / Math.max(2, Math.floor(width / 220))
            cellHeight: cellWidth * 0.62
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            model: win.pictures
            reuseItems: true
            cacheBuffer: 0

            delegate: Thumb {
                required property string modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight
                video: WallpaperSvc.isVideo(modelData)
                file: WallpaperSvc.pictureOf(modelData)
                caption: modelData.split("/").pop()
                chosen: (win.target && WallpaperSvc.own[win.target] || WallpaperSvc.chosen) === modelData
                marked: grid.activeFocus || field.activeFocus ? grid.currentIndex === index : false
                onClicked: win.choose(modelData)
            }
        }
        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: win.tab === "pictures" && win.pictures.length === 0
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
            text: WallpaperSvc.looking ? "Looking for pictures…" : WallpaperSvc.all.length ? "No picture has this name" : `There are no pictures in ${Paths.shortenHome(WallpaperSvc.folder)}.\nPut some there, or choose another folder in the settings.`
            color: Theme.overSurfaceVariant
        }

        // ----- colors -----
        ThemeList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: win.tab === "themes"
            words: field.text
        }

        // ----- from the web -----
        RowLayout {
            visible: win.tab === "web"
            spacing: Appearance.padding.small
            TextButton {
                icon: "trending_up"
                text: "Popular on Wallhaven"
                onClicked: {
                    win.page = 1;
                    field.clear();
                    WallpaperSvc.searchWallhaven("", 1);
                }
            }
            TextButton {
                icon: "today"
                text: "Bing's pictures of the week"
                onClicked: WallpaperSvc.searchBing()
            }
            StyledText {
                Layout.fillWidth: true
                text: WallpaperSvc.fetching ? `Loading ${WallpaperSvc.fetching}…` : WallpaperSvc.status
                color: Theme.overSurfaceVariant
            }
        }
        GridView {
            id: web
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: win.tab === "web"
            clip: true
            cellWidth: width / Math.max(2, Math.floor(width / 220))
            cellHeight: cellWidth * 0.62
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            model: win.tab === "web" ? WallpaperSvc.found : []
            onAtYEndChanged: {
                // The next page when you get to the end
                if (atYEnd && count > 0 && WallpaperSvc.found[0].full.includes("wallhaven"))
                    WallpaperSvc.searchWallhaven(field.text, ++win.page);
            }

            delegate: Thumb {
                required property var modelData
                width: web.cellWidth
                height: web.cellHeight
                url: modelData.small
                caption: modelData.title
                busy: WallpaperSvc.fetching === modelData.name
                onClicked: WallpaperSvc.download(modelData)
            }
        }
    }

    component Thumb: Item {
        id: thumb
        property string file: ""
        property string url: file ? `file://${file.split("/").map(encodeURIComponent).join("/")}` : ""
        property string caption: ""
        property bool chosen: false
        property bool marked: false
        property bool video: false
        property bool busy: false
        signal clicked()

        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 5
            radius: Appearance.rounding.normal
            color: Theme.surfaceContainerHigh

            Image {
                anchors.fill: parent
                source: thumb.url
                sourceSize: Qt.size(320, 200)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity {
                    Anim {}
                }
            }
            MaterialIcon {
                anchors.centerIn: parent
                visible: thumb.video || thumb.busy
                text: thumb.busy ? "downloading" : "play_circle"
                font.pixelSize: 34
                color: "white"
            }
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 24
                visible: over.containsMouse
                color: "#99000000"
                StyledText {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    text: thumb.caption
                    color: "white"
                    font.pixelSize: Appearance.font.small
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: Appearance.rounding.normal + 2
            color: "transparent"
            border.width: thumb.chosen || thumb.marked ? 3 : 0
            border.color: thumb.chosen ? Theme.primary : Theme.outline
        }
        MouseArea {
            id: over
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: thumb.clicked()
        }
    }
}
