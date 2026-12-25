import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Qt.labs.folderlistmodel
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** The files in your Desktop folder. Two clicks open one, and you can drag them into apps. */
Scope {
    id: root

    property string folder: ""

    Process {
        running: true
        command: ["sh", "-c", 'd=$(xdg-user-dir DESKTOP 2>/dev/null); [ -n "$d" ] && [ "$d" != "$HOME" ] && [ "$d" != "$HOME/" ] || d="$HOME/Desktop"; [ -d "$d" ] && echo "$d"']
        stdout: StdioCollector {
            onStreamFinished: root.folder = text.trim()
        }
    }

    FolderListModel {
        id: files
        folder: root.folder ? `file://${root.folder}` : ""
        showDirsFirst: true
        nameFilters: ["*"]
        sortField: FolderListModel.Name
    }

    Variants {
        model: root.folder && files.count > 0 ? Quickshell.screens.slice(0, 1) : []

        PanelWindow {
            id: win
            required property var modelData
            readonly property int cell: 104

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Normal     // beside the bar
            exclusiveZone: 0
            WlrLayershell.namespace: "aether-desktop"
            WlrLayershell.layer: WlrLayer.Bottom
            anchors { left: true; top: true; bottom: true }
            margins { left: 12; top: 12; bottom: 12 }
            implicitWidth: Math.max(cell, flow.width)

            Flow {
                id: flow
                height: parent.height
                width: childrenRect.width
                flow: Flow.TopToBottom
                spacing: 4

                Repeater {
                    model: files

                    StyledRect {
                        id: thing
                        required property string fileName
                        required property string filePath
                        required property bool fileIsDir
                        required property string fileSuffix
                        readonly property var app: fileSuffix === "desktop" ? Apps.find(fileName.replace(/\.desktop$/, "")) : null
                        readonly property bool picture: ["png", "jpg", "jpeg", "webp", "svg", "avif"].includes(fileSuffix.toLowerCase())

                        width: win.cell - 4
                        height: win.cell
                        color: pointer.containsMouse ? Theme.alpha(Theme.surface, 0.45) : "transparent"

                        Drag.active: pointer.drag.active
                        Drag.dragType: Drag.Automatic
                        Drag.mimeData: ({ "text/uri-list": `file://${filePath.split("/").map(encodeURIComponent).join("/")}` })
                        Drag.supportedActions: Qt.CopyAction

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 2

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Image {
                                    anchors.fill: parent
                                    visible: thing.picture
                                    source: thing.picture ? thing.Drag.mimeData["text/uri-list"] : ""
                                    sourceSize: Qt.size(128, 128)
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                }
                                AppIcon {
                                    anchors.centerIn: parent
                                    visible: thing.app !== null
                                    name: thing.app?.icon ?? ""
                                    size: 48
                                }
                                MaterialIcon {
                                    anchors.centerIn: parent
                                    visible: !thing.picture && !thing.app
                                    text: thing.fileIsDir ? "folder" : Icons.file(thing.fileSuffix)
                                    fill: 1
                                    font.pixelSize: 46
                                    color: thing.fileIsDir ? Theme.primary : Theme.secondary
                                }
                            }
                            StyledText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: thing.app?.name ?? thing.fileName
                                font.pixelSize: Appearance.font.small
                                font.weight: Font.Medium
                                wrapMode: Text.WrapAnywhere
                                maximumLineCount: 2
                                // On any picture, bright or dark
                                color: "white"
                                style: Text.Outline
                                styleColor: Qt.rgba(0, 0, 0, 0.55)
                            }
                        }

                        PressArea {
                            id: pointer
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            drag.target: ghost
                            onDoubleClicked: event => {
                                if (event.button === Qt.LeftButton)
                                    thing.open();
                            }
                            onUsed: button => {
                                if (button === Qt.RightButton)
                                    menu.open(thing, [
                                        { name: "Open", symbol: "open_in_new", run: () => thing.open() },
                                        { name: "Show the folder", symbol: "folder_open", run: () => Apps.openWith(root.folder) },
                                        { name: "Copy its place", symbol: "content_copy", run: () => Apps.copy(thing.filePath) },
                                        { name: "Move to the trash", symbol: "delete", danger: true, line: true, run: () => Quickshell.execDetached(["gio", "trash", "--", thing.filePath]) }
                                    ]);
                            }
                        }
                        Item {
                            id: ghost
                        }

                        function open(): void {
                            app ? Apps.launch(app, null) : Apps.openWith(filePath);
                        }
                    }
                }
            }

            ContextMenu {
                id: menu
                side: Edges.Right
            }
        }
    }
}
