import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win
    required property var main

    name: "download"
    implicitWidth: 520

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        StyledTextField {
            id: field
            Layout.fillWidth: true
            focus: true
            placeholderText: "Paste a link to a video or a song"
            onAccepted: win.load(false)
        }
        RowLayout {
            spacing: Appearance.padding.small
            TextButton {
                kind: "filled"
                icon: "video_file"
                text: "Video"
                enabled: field.text.trim() !== ""
                onClicked: win.load(false)
            }
            TextButton {
                icon: "audio_file"
                text: "Only the sound"
                enabled: field.text.trim() !== ""
                onClicked: win.load(true)
            }
            Item { Layout.fillWidth: true }
            IconButton {
                icon: "folder_open"
                onClicked: Apps.openWith(win.main.folder)
                Hint { text: "Open the folder" }
            }
            IconButton {
                visible: win.main.jobs.some(j => j.state !== "runs" && j.state !== "waits")
                icon: "clear_all"
                onClicked: win.main.clear()
                Hint { text: "Clear the list. The files stay" }
            }
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 420)
            visible: count > 0
            clip: true
            spacing: 2
            model: Rows {
                of: win.main.jobs
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var job: win.main.jobs[index] ?? ({ state: "", title: "", address: "", done: 0 })
                readonly property bool runs: job.state === "runs"

                width: view.width
                implicitHeight: 58

                StateLayer {
                    visible: row.job.state === "done"
                    radius: Appearance.rounding.small
                    onClicked: Apps.openWith(row.job.file)
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.small
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: row.job.state === "failed" ? "error" : row.job.sound ? "audio_file" : "video_file"
                        color: row.job.state === "failed" ? Theme.error : row.job.state === "done" ? Theme.primary : Theme.outline
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            Layout.fillWidth: true
                            text: row.job.title || row.job.address.replace(/^https?:\/\/(www\.)?/, "")
                            elide: Text.ElideRight
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 4
                            visible: row.runs
                            radius: 2
                            color: Theme.raised(Theme.surfaceContainerHighest)
                            Rectangle {
                                width: parent.width * row.job.done
                                height: parent.height
                                radius: 2
                                color: Theme.primary
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: ({ waits: "Waits", stopped: "Stopped", failed: row.job.problem, done: "Click to open it", runs: [`${Math.floor(row.job.done * 100)} %`, row.job.speed, row.job.left ? `${row.job.left} left` : ""].filter(t => t).join("  ·  ") })[row.job.state] ?? ""
                            elide: Text.ElideRight
                            color: Theme.overSurfaceVariant
                            font.pixelSize: Appearance.font.small
                        }
                    }
                    IconButton {
                        readonly property bool active: row.runs || row.job.state === "waits"
                        visible: row.job.state !== "done"
                        icon: active ? "close" : "refresh"
                        onClicked: active ? win.main.stop(row.job) : win.main.again(row.job)
                        Hint { text: row.runs ? "Stop" : "Try again" }
                    }
                }
            }
        }
    }

    function load(sound: bool): void {
        if (!field.text.trim())
            return;
        main.add(field.text, sound);
        field.clear();
    }
}
