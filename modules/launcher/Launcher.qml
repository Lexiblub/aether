import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets
import "../../utils/Fuzzy.js" as Fuzzy

PanelWindow {
    id: win

    visible: Visibilities.launcher
    color: "transparent"
    WlrLayershell.namespace: "aether-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: Math.round(screen.height * 0.18)
    implicitWidth: Config.launcher.width
    implicitHeight: content.implicitHeight

    readonly property string query: field.text
    readonly property string mode: [":", ";", ">"].includes(query.charAt(0)) ? query.charAt(0) : ""
    readonly property string needle: mode ? query.slice(1) : query
    property int selected: 0

    // Every result has a name and run(), and may have a desc and one of these
    // pictures: app (icon name), symbol (Material symbol) or glyph (emoji)
    readonly property list<var> results: {
        const max = Config.launcher.maxResults;
        switch (mode) {
        case ":":
            return Fuzzy.filter(needle, emojiFile.parsed, e => [e.n, e.k], max).map(e => ({
                name: e.n, glyph: e.e, run: () => Quickshell.execDetached(["wl-copy", e.e])
            }));
        case ";":
            return Fuzzy.filter(needle, ClipboardSvc.entries, e => [e.preview], max).map(e => ({
                name: e.preview, symbol: e.isImage ? "image" : "notes", run: () => ClipboardSvc.copy(e.line)
            }));
        case ">":
            return Fuzzy.filter(needle, actions, a => [a.name, a.desc], max);
        }
        const visibleApps = DesktopEntries.applications.values.filter(a => !a.noDisplay)
            .sort((a, b) => a.name.localeCompare(b.name));
        const apps = Fuzzy.filter(needle, visibleApps, a => [a.name, a.genericName, a.comment], max).map(a => ({
            name: a.name, desc: a.comment || a.genericName, app: a.icon, run: () => a.execute()
        }));
        if (needle && Config.launcher.showActions)
            apps.push(...Fuzzy.filter(needle, actions, a => [a.name], 2));
        return apps.slice(0, max);
    }

    HyprlandFocusGrab {
        windows: [win]
        active: win.visible
        onCleared: Visibilities.close("launcher")
    }

    onVisibleChanged: {
        if (visible) {
            field.text = Visibilities.launcherMode;
            selected = 0;
            ClipboardSvc.refresh();
            field.forceActiveFocus();
        }
    }

    onQueryChanged: selected = 0

    function activate(item): void {
        if (!item)
            return;
        Visibilities.close("launcher");
        item.run();
    }

    readonly property list<var> actions: [
        { symbol: "lock", name: "Lock", desc: "Lock the session", run: () => Visibilities.locked = true },
        { symbol: "settings", name: "Settings", desc: "Open the Aether settings app", run: () => Visibilities.open("settings", "") },
        { symbol: "wallpaper", name: "Random wallpaper", desc: "Pick a random wallpaper", run: () => WallpaperSvc.random() },
        { symbol: "palette", name: "Dynamic colors", desc: "Generate scheme from wallpaper", run: () => WallpaperSvc.setScheme("dynamic") },
        { symbol: "screenshot_region", name: "Screenshot", desc: "Capture a region", run: () => Quickshell.execDetached([`${Paths.scripts}/screenshot.sh`, "region"]) },
        { symbol: "screen_record", name: "Record screen", desc: "Toggle screen recording", run: () => Quickshell.execDetached([`${Paths.scripts}/record.sh`, "toggle"]) },
        { symbol: "colorize", name: "Color picker", desc: "Pick a color from the screen", run: () => Quickshell.execDetached([`${Paths.scripts}/colorpick.sh`]) },
        { symbol: "notifications_off", name: "Do not disturb", desc: "Toggle notification popups", run: () => Notifs.toggleDnd() },
        { symbol: "smart_toy", name: "Assistant", desc: "Open the AI assistant", run: () => Visibilities.open("assistant", "") },
        { symbol: "delete_sweep", name: "Wipe clipboard", desc: "Clear all clipboard history", run: () => ClipboardSvc.wipe() }
    ]

    FileView {
        id: emojiFile
        path: `${Paths.data}/data/emoji.json`
        property list<var> parsed: []
        onLoaded: {
            try {
                parsed = JSON.parse(text());
            } catch (e) {
                parsed = [];
            }
        }
    }

    StyledRect {
        id: content
        anchors.fill: parent
        color: Theme.panel(Theme.surfaceContainer)
        radius: Appearance.rounding.large
        border.width: 1
        border.color: Theme.outlineVariant
        implicitHeight: layout.implicitHeight + Appearance.padding.large * 2

        ColumnLayout {
            id: layout
            anchors.fill: parent
            anchors.margins: Appearance.padding.large
            spacing: Appearance.padding.normal

            RowLayout {
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: win.mode === ":" ? "mood" : win.mode === ";" ? "content_paste" : win.mode === ">" ? "bolt" : "search"
                    color: Theme.primary
                }

                TextInput {
                    id: field
                    Layout.fillWidth: true
                    color: Theme.overSurface
                    font.family: Appearance.font.family
                    font.pixelSize: Appearance.font.large
                    clip: true

                    Keys.onUpPressed: win.selected = Math.max(0, win.selected - 1)
                    Keys.onDownPressed: win.selected = Math.min(win.results.length - 1, win.selected + 1)
                    Keys.onReturnPressed: win.activate(win.results[win.selected])
                    Keys.onEnterPressed: win.activate(win.results[win.selected])
                    Keys.onEscapePressed: Visibilities.close("launcher")
                    Keys.onTabPressed: win.selected = Math.min(win.results.length - 1, win.selected + 1)

                    StyledText {
                        visible: !field.text
                        text: "Search apps —  : emoji   ; clipboard   > actions"
                        color: Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.large
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.outlineVariant
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: win.results

                    StyledRect {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property bool sel: index === win.selected

                        Layout.fillWidth: true
                        implicitHeight: 44
                        radius: Appearance.rounding.normal
                        color: sel ? Theme.primaryContainer : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Appearance.padding.normal
                            anchors.rightMargin: Appearance.padding.normal
                            spacing: Appearance.padding.normal

                            AppIcon {
                                visible: row.modelData.app !== undefined
                                size: 28
                                name: row.modelData.app ?? ""
                            }

                            StyledText {
                                visible: text.length > 0
                                text: row.modelData.glyph ?? ""
                                font.pixelSize: 24
                            }

                            MaterialIcon {
                                visible: text.length > 0
                                text: row.modelData.symbol ?? ""
                                color: row.sel ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: row.modelData.name
                                    color: row.sel ? Theme.overPrimaryContainer : Theme.overSurface
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: row.modelData.desc ?? ""
                                    font.pixelSize: Appearance.font.small
                                    color: row.sel ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                                    opacity: 0.8
                                }
                            }
                        }

                        StateLayer {
                            onClicked: win.activate(row.modelData)
                        }
                    }
                }

                StyledText {
                    visible: win.results.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    Layout.margins: Appearance.padding.large
                    text: win.mode === ";" ? "Clipboard history is empty" : "No results"
                    color: Theme.overSurfaceVariant
                }
            }
        }
    }
}
