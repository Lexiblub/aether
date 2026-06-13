import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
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
    property list<var> results: []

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
            recompute();
        }
    }

    onQueryChanged: {
        selected = 0;
        recompute();
    }

    function recompute(): void {
        const max = Config.launcher.maxResults;
        if (mode === ":") {
            results = Fuzzy.filter(needle, emojiData.list, e => [e.n, e.k], max);
        } else if (mode === ";") {
            results = Fuzzy.filter(needle, ClipboardSvc.entries, e => [e.preview], max);
        } else if (mode === ">") {
            results = Fuzzy.filter(needle, actions, a => [a.name, a.desc], max);
        } else {
            const apps = DesktopEntries.applications.values.filter(a => !a.noDisplay);
            results = Fuzzy.filter(needle, apps, a => [a.name, a.genericName, a.comment], max);
        }
    }

    function activate(item): void {
        if (!item)
            return;
        if (mode === ":")
            Quickshell.execDetached(["wl-copy", item.e]);
        else if (mode === ";")
            ClipboardSvc.copy(item.line);
        else if (mode === ">")
            item.run();
        else
            item.execute();
        Visibilities.close("launcher");
    }

    readonly property list<var> actions: [
        { icon: "lock", name: "Lock", desc: "Lock the session", run: () => Visibilities.locked = true },
        { icon: "settings", name: "Settings", desc: "Open the Aether settings app", run: () => Visibilities.open("settings", "") },
        { icon: "wallpaper", name: "Random wallpaper", desc: "Pick a random wallpaper", run: () => WallpaperSvc.random() },
        { icon: "palette", name: "Dynamic colors", desc: "Generate scheme from wallpaper", run: () => WallpaperSvc.setScheme("dynamic") },
        { icon: "screenshot_region", name: "Screenshot", desc: "Capture a region", run: () => Quickshell.execDetached([`${Paths.scripts}/screenshot.sh`, "region"]) },
        { icon: "screen_record", name: "Record screen", desc: "Toggle screen recording", run: () => Quickshell.execDetached([`${Paths.scripts}/record.sh`, "toggle"]) },
        { icon: "colorize", name: "Color picker", desc: "Pick a color from the screen", run: () => Quickshell.execDetached([`${Paths.scripts}/colorpick.sh`]) },
        { icon: "notifications_off", name: "Do not disturb", desc: "Toggle notification popups", run: () => Notifs.toggleDnd() },
        { icon: "smart_toy", name: "Assistant", desc: "Open the AI assistant", run: () => Visibilities.open("assistant", "") },
        { icon: "delete_sweep", name: "Wipe clipboard", desc: "Clear all clipboard history", run: () => ClipboardSvc.wipe() }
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
    readonly property var emojiData: ({ list: emojiFile.parsed })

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
                    color: Theme.onSurface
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
                        color: Theme.onSurfaceVariant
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

                            // App icon
                            IconImage {
                                visible: win.mode === ""
                                implicitSize: 28
                                source: win.mode === "" ? Quickshell.iconPath(row.modelData.icon, "application-x-executable") : ""
                            }

                            // Emoji glyph
                            StyledText {
                                visible: win.mode === ":"
                                text: win.mode === ":" ? row.modelData.e : ""
                                font.pixelSize: 24
                            }

                            // Action / clipboard icon
                            MaterialIcon {
                                visible: win.mode === ">" || win.mode === ";"
                                text: win.mode === ">" ? row.modelData.icon
                                    : (row.modelData.isImage ? "image" : "notes")
                                color: row.sel ? Theme.onPrimaryContainer : Theme.onSurfaceVariant
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: win.mode === ":" ? row.modelData.n
                                        : win.mode === ";" ? row.modelData.preview
                                        : row.modelData.name
                                    color: row.sel ? Theme.onPrimaryContainer : Theme.onSurface
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: win.mode === ">" ? row.modelData.desc
                                        : win.mode === "" ? (row.modelData.comment || row.modelData.genericName || "")
                                        : ""
                                    font.pixelSize: Appearance.font.small
                                    color: row.sel ? Theme.onPrimaryContainer : Theme.onSurfaceVariant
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
                    color: Theme.onSurfaceVariant
                }
            }
        }
    }
}
