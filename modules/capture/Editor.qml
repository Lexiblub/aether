import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Draw on a picture, cut it, hide something in it. The original file stays as it is. */
FloatingWindow {
    id: win

    readonly property string file: Capture.editing
    readonly property real density: Math.max(1, screen?.devicePixelRatio ?? 1)
    property real zoom: 0               // 0: as large as fits
    readonly property real scaling: zoom || Math.min(1 / density, (space.width - 24) / drawing.shown.width, (space.height - 24) / drawing.shown.height)

    title: "Edit picture"
    color: Theme.surface
    implicitWidth: Math.max(760, Math.min((screen?.width ?? 1400) * 0.85, still.sourceSize.width / density + 40))
    implicitHeight: Math.max(480, Math.min((screen?.height ?? 900) * 0.85, still.sourceSize.height / density + 150))
    onClosed: Capture.editing = ""

    /** Everything as a new picture in this file. */
    function write(file: string, done): void {
        drawing.finish();
        frame.grabToImage(result => {
            if (result.saveToFile(file))
                done(file);
            else
                Indicator.say("error", `Could not save ${file}`);
        }, Qt.size(Math.round(drawing.shown.width), Math.round(drawing.shown.height)));
    }

    function copy(): void {
        write(`${Capture.place}/copied.png`, file => {
            Quickshell.execDetached(["sh", "-c", 'wl-copy -t image/png < "$1"', "sh", file]);
            Capture.editing = "";
            Indicator.say("content_copy", "Copied");
        });
    }

    function save(): void {
        const name = file.split("/").pop().replace(/\.\w+$/, "").replace(/ \(edited\)$/, "");
        const temporary = file.startsWith(Capture.place);
        const target = temporary ? Capture.nameFor(Config.capture.folder, "Picture", "png") : `${file.slice(0, file.lastIndexOf("/"))}/${name} (edited).png`;
        write(target, () => {
            Quickshell.execDetached(["chmod", "600", target]);
            Capture.editing = "";
            Indicator.say("save", `Saved as ${target.split("/").pop()}`);
        });
    }

    function pin(): void {
        const file = `${Capture.place}/pin-${Date.now()}.png`;
        write(file, () => {
            Capture.editing = "";
            Capture.pin(file, -1, -1, drawing.shown.width / density, drawing.shown.height / density);
        });
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: tools.implicitHeight + Appearance.padding.small * 2
            radius: 0
            color: Theme.surfaceContainer

            DrawingTools {
                id: tools
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Appearance.padding.small
                drawing: drawing
                // Large pictures get thicker pens
                unit: Math.max(1, Math.min(still.sourceSize.width, still.sourceSize.height) / 700)
            }
        }

        Flickable {
            id: space
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: Math.max(width, frame.width * win.scaling + 24)
            contentHeight: Math.max(height, frame.height * win.scaling + 24)
            interactive: false
            clip: true

            WheelHandler {
                acceptedModifiers: Qt.ControlModifier
                onWheel: event => win.zoom = Math.max(0.1, Math.min(8, win.scaling * (event.angleDelta.y > 0 ? 1.15 : 0.87)))
            }
            WheelHandler {
                acceptedModifiers: Qt.NoModifier
                onWheel: event => {
                    space.contentY = Math.max(0, Math.min(space.contentHeight - space.height, space.contentY - event.angleDelta.y / 2));
                    space.contentX = Math.max(0, Math.min(space.contentWidth - space.width, space.contentX - event.angleDelta.x / 2));
                }
            }

            Item {
                width: frame.width * win.scaling
                height: frame.height * win.scaling
                x: Math.max(12, (space.contentWidth - width) / 2)
                y: Math.max(12, (space.contentHeight - height) / 2)

                Item {
                    // One unit in here is one pixel of the picture
                    id: frame
                    width: drawing.shown.width
                    height: drawing.shown.height
                    scale: win.scaling
                    transformOrigin: Item.TopLeft
                    clip: true

                    Item {
                        x: -drawing.shown.x
                        y: -drawing.shown.y
                        width: still.width
                        height: still.height

                        Image {
                            id: still
                            source: win.file ? `file://${win.file}` : ""
                            width: sourceSize.width
                            height: sourceSize.height
                            cache: false
                            autoTransform: true
                            mipmap: true
                        }
                        Drawing {
                            id: drawing
                            anchors.fill: parent
                            picture: still
                            onWritten: keys.forceActiveFocus()
                        }
                    }
                }
            }
        }

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 0
            color: Theme.surfaceContainer

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Appearance.padding.large
                anchors.rightMargin: Appearance.padding.large
                spacing: Appearance.padding.small

                StyledText {
                    Layout.fillWidth: true
                    text: still.status === Image.Error ? "This picture can't be opened" : `${Math.round(drawing.shown.width)} × ${Math.round(drawing.shown.height)}   ${Math.round(win.scaling * win.density * 100)}%`
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
                TextButton {
                    kind: "plain"
                    icon: "text_select_start"
                    text: "Text"
                    onClicked: win.write(`${Capture.place}/read.png`, file => Capture.read("text", file))
                }
                TextButton {
                    kind: "plain"
                    icon: "keep"
                    text: "Pin"
                    onClicked: win.pin()
                }
                TextButton {
                    icon: "save"
                    text: "Save"
                    onClicked: win.save()
                }
                TextButton {
                    kind: "filled"
                    icon: "content_copy"
                    text: "Copy"
                    onClicked: win.copy()
                }
            }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier;
            if (ctrl && event.key === Qt.Key_C)
                win.copy();
            else if (ctrl && event.key === Qt.Key_S)
                win.save();
            else if (ctrl && event.key === Qt.Key_0)
                win.zoom = 0;
            else if (event.key === Qt.Key_Escape)
                Capture.editing = "";
            else if (!tools.keyPressed(event))
                return;
            event.accepted = true;
        }
    }
}
