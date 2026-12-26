import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

RowLayout {
    id: root

    spacing: Appearance.padding.large

    Component.onCompleted: {
        Timers.watchers++;
        field.forceActiveFocus();
    }
    Component.onDestruction: Timers.watchers--

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Appearance.padding.normal

        StyledTextField {
            id: field
            Layout.fillWidth: true
            focus: true
            placeholderText: "10m tea,  at 15:30 call Kim,  every 45m drink"
            onAccepted: {
                const when = Timers.start(text);
                said.text = when ? `Rings ${when}` : "I did not find a time in it";
                if (when)
                    clear();
            }
        }
        StyledText {
            id: said
            visible: text !== ""
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }

        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            Repeater {
                model: [1, 3, 5, 10, 15, 30, 60]

                TextButton {
                    required property int modelData
                    text: modelData < 60 ? `${modelData} min` : "1 h"
                    onClicked: Timers.start(`${modelData}m`)
                }
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: rows.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: rows
                width: parent.width
                spacing: Appearance.padding.small

                Repeater {
                    model: [...Timers.list].filter(t => t.kind !== "pomodoro").sort((a, b) => a.at - b.at)

                    StyledRect {
                        id: row

                        required property var modelData
                        readonly property bool counts: modelData.length > 0
                        readonly property bool paused: modelData.left !== undefined

                        Layout.fillWidth: true
                        implicitHeight: 60
                        color: Theme.raised(Theme.surfaceContainer)
                        opacity: modelData.off ? 0.6 : 1

                        // How much of it is over
                        Rectangle {
                            visible: row.counts
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: Appearance.padding.normal
                            anchors.bottomMargin: 4
                            width: (parent.width - Appearance.padding.normal * 2) * Math.min(1, Timers.remaining(row.modelData) / Math.max(1, row.modelData.length))
                            height: 3
                            radius: 1.5
                            color: Theme.primary
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Appearance.padding.normal
                            anchors.rightMargin: Appearance.padding.small
                            spacing: Appearance.padding.small

                            StyledText {
                                text: row.counts ? When.digits(Timers.remaining(row.modelData)) : Qt.formatTime(new Date(row.modelData.at), Config.bar.clock24h ? "HH:mm" : "h:mm AP")
                                font.pixelSize: Appearance.font.larger
                                font.weight: 600
                                font.features: ({ tnum: 1 })
                                color: row.paused ? Theme.overSurfaceVariant : Theme.primary
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: row.modelData.label || ({ timer: "Timer", alarm: "Alarm", reminder: "Reminder" })[row.modelData.kind]
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: row.paused ? "Paused" : row.modelData.every ? `every ${When.duration(row.modelData.every)}` : row.modelData.days.length ? When.dayNames(row.modelData.days) : row.counts ? `of ${When.duration(row.modelData.length)}` : When.describe(row.modelData.at).split(",")[0]
                                    font.pixelSize: Appearance.font.small
                                    color: Theme.overSurfaceVariant
                                }
                            }
                            TextButton {
                                visible: row.counts
                                implicitHeight: 28
                                kind: "plain"
                                text: "+1 min"
                                onClicked: Timers.longer(row.modelData, 60000)
                            }
                            IconButton {
                                visible: row.counts
                                icon: row.paused ? "play_arrow" : "pause"
                                iconSize: Appearance.font.large
                                onClicked: row.paused ? Timers.resume(row.modelData) : Timers.pause(row.modelData)
                            }
                            StyledSwitch {
                                visible: !row.counts
                                scale: 0.8
                                on: !row.modelData.off
                                onClicked: Timers.toggle(row.modelData)
                            }
                            IconButton {
                                icon: "close"
                                iconSize: Appearance.font.large
                                onClicked: Timers.remove(row.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        Layout.preferredWidth: 270
        Layout.maximumWidth: 270
        Layout.fillHeight: true
        spacing: Appearance.padding.normal

        // ----- pomodoro -----
        StyledRect {
            Layout.fillWidth: true
            implicitHeight: focus.implicitHeight + Appearance.padding.large * 2
            radius: Appearance.rounding.large
            color: Theme.raised(Theme.surfaceContainer)

            ColumnLayout {
                id: focus
                anchors.fill: parent
                anchors.margins: Appearance.padding.large
                spacing: Appearance.padding.small

                readonly property var phase: Timers.pomodoro

                StyledText {
                    text: focus.phase?.label ?? "Focus in rounds"
                    font.weight: 600
                }
                StyledText {
                    text: When.digits(focus.phase ? Timers.remaining(focus.phase) : Config.time.work * 60000)
                    font.pixelSize: Appearance.font.huge
                    font.weight: 600
                    font.features: ({ tnum: 1 })
                    color: focus.phase?.phase === "work" ? Theme.primary : focus.phase ? Theme.tertiary : Theme.overSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    text: `${Config.time.work} min of work, then ${Config.time.rest} min of rest. A long rest after four rounds.`
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
                RowLayout {
                    spacing: Appearance.padding.small

                    TextButton {
                        kind: "filled"
                        icon: focus.phase ? "stop" : "play_arrow"
                        text: focus.phase ? "Stop" : "Start"
                        onClicked: focus.phase ? Timers.stopPomodoro() : Timers.startPomodoro()
                    }
                    IconButton {
                        visible: focus.phase !== null
                        icon: focus.phase?.left !== undefined ? "play_arrow" : "pause"
                        iconSize: Appearance.font.large
                        onClicked: focus.phase.left !== undefined ? Timers.resume(focus.phase) : Timers.pause(focus.phase)
                    }
                    IconButton {
                        visible: focus.phase !== null
                        icon: "skip_next"
                        iconSize: Appearance.font.large
                        onClicked: Timers.nextPhase(focus.phase)
                    }
                }
            }
        }

        // ----- stopwatch -----
        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Appearance.rounding.large
            color: Theme.raised(Theme.surfaceContainer)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Appearance.padding.large
                spacing: Appearance.padding.small

                StyledText {
                    text: "Stopwatch"
                    font.weight: 600
                }
                StyledText {
                    text: When.digits(Timers.stopwatchTime)
                    font.pixelSize: Appearance.font.huge
                    font.weight: 600
                    font.features: ({ tnum: 1 })
                    color: Timers.stopwatch.running ? Theme.primary : Theme.overSurfaceVariant
                }
                RowLayout {
                    spacing: Appearance.padding.small

                    TextButton {
                        kind: "filled"
                        icon: Timers.stopwatch.running ? "pause" : "play_arrow"
                        text: Timers.stopwatch.running ? "Pause" : "Start"
                        onClicked: Timers.toggleStopwatch()
                    }
                    IconButton {
                        visible: Timers.stopwatch.running
                        icon: "flag"
                        iconSize: Appearance.font.large
                        onClicked: Timers.lap()
                    }
                    IconButton {
                        visible: !Timers.stopwatch.running && Timers.stopwatchTime > 0
                        icon: "restart_alt"
                        iconSize: Appearance.font.large
                        onClicked: Timers.resetStopwatch()
                    }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: Timers.stopwatch.laps

                    delegate: RowLayout {
                        required property var modelData
                        required property int index
                        width: ListView.view.width

                        StyledText {
                            Layout.fillWidth: true
                            text: `Lap ${Timers.stopwatch.laps.length - index}`
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                        StyledText {
                            text: When.digits(modelData - (Timers.stopwatch.laps[index + 1] ?? 0))
                            font.pixelSize: Appearance.font.small
                        }
                    }
                }
            }
        }
    }
}
