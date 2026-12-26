import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

RowLayout {
    id: root

    readonly property var events: {
        Agenda.version;
        const d = new Date(month.selected);
        return Agenda.between(month.selected, new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).getTime());
    }

    spacing: Appearance.padding.large

    Component.onCompleted: Agenda.refresh()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    ColumnLayout {
        Layout.fillHeight: true
        Layout.preferredWidth: 330
        Layout.maximumWidth: 330
        spacing: Appearance.padding.normal

        MonthView {
            id: month
            Layout.fillWidth: true
            today: clock.date
        }

        // ----- elsewhere -----
        Repeater {
            model: Config.time.places

            RowLayout {
                required property string modelData
                readonly property var there: {
                    WorldClocks.offsets;
                    return WorldClocks.timeIn(modelData, clock.date);
                }

                Layout.fillWidth: true
                Layout.leftMargin: Appearance.padding.small
                Layout.rightMargin: Appearance.padding.small

                StyledText {
                    Layout.fillWidth: true
                    text: WorldClocks.cityOf(modelData)
                }
                StyledText {
                    text: `${there.day ? `${there.day}, ` : ""}${there.ahead >= 0 ? "+" : "−"}${Math.abs(there.ahead)} h`
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
                StyledText {
                    text: there.time
                    font.weight: 600
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Appearance.padding.small

        // ----- the day -----
        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: Qt.formatDate(new Date(month.selected), "dddd, d MMMM")
                font.weight: 600
            }
            StyledText {
                readonly property var forecast: Weather.days.find(d => root.sameDay(d.at, month.selected)) ?? null
                visible: forecast !== null
                text: forecast ? `${Math.round(forecast.max)}° / ${Math.round(forecast.min)}°` : ""
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 1
            contentHeight: day.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: day
                width: parent.width
                spacing: 4

                Repeater {
                    model: root.events

                    StyledRect {
                        id: event

                        required property var modelData
                        readonly property bool past: modelData.end < clock.date.getTime() && !modelData.allDay

                        Layout.fillWidth: true
                        implicitHeight: Math.max(44, words.implicitHeight + Appearance.padding.small * 2)
                        color: Theme.raised(Theme.surfaceContainer)
                        opacity: past ? 0.55 : 1

                        Rectangle {
                            x: 6
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4
                            height: parent.height - 14
                            radius: 2
                            color: Agenda.colorOf(event.modelData.color)
                        }

                        ColumnLayout {
                            id: words
                            anchors.left: parent.left
                            anchors.right: join.visible ? join.left : remove.left
                            anchors.leftMargin: 20
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                text: event.modelData.summary || "Appointment"
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: [event.modelData.allDay ? "All day" : `${Qt.formatTime(new Date(event.modelData.start), "HH:mm")} – ${Qt.formatTime(new Date(event.modelData.end), "HH:mm")}`,
                                    event.modelData.meeting && event.modelData.location.includes(event.modelData.meeting) ? "" : event.modelData.location.split("\n")[0], Agenda.calendars.length > 1 ? event.modelData.calendar : ""].filter(t => t).join("  ·  ")
                                font.pixelSize: Appearance.font.small
                                color: Theme.overSurfaceVariant
                            }
                        }

                        HoverHandler {
                            id: over
                        }
                        TextButton {
                            id: join
                            visible: !!event.modelData.meeting && !event.past
                            anchors.right: remove.visible ? remove.left : parent.right
                            anchors.rightMargin: Appearance.padding.small
                            anchors.verticalCenter: parent.verticalCenter
                            implicitHeight: 28
                            // The next one stands out, from ten minutes before it begins
                            kind: event.modelData.start - clock.date.getTime() < 600000 ? "filled" : "tonal"
                            icon: "video_call"
                            text: "Join"
                            onClicked: {
                                Visibilities.close("dashboard");
                                Apps.openWith(event.modelData.meeting);
                            }
                        }
                        IconButton {
                            id: remove
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: event.modelData.own && over.hovered
                            icon: "delete"
                            iconSize: Appearance.font.normal
                            onClicked: Agenda.remove(event.modelData.uid)
                            Hint {
                                text: event.modelData.repeats ? "Delete it on every day" : "Delete"
                                side: Edges.Top
                            }
                        }
                    }
                }

                StyledText {
                    visible: root.events.length === 0
                    Layout.margins: Appearance.padding.small
                    text: "Nothing planned"
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }

        StyledTextField {
            Layout.fillWidth: true
            placeholderText: "15:00 dentist, every monday 18:00 gym…"
            onAccepted: {
                if (Agenda.add(text, month.selected))
                    clear();
            }
        }

        // ----- to do -----
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Appearance.padding.small

            StyledText {
                Layout.fillWidth: true
                text: Todo.open ? `To do (${Todo.open})` : "To do"
                font.weight: 600
            }
            TextButton {
                visible: Todo.list.some(t => t.done)
                implicitHeight: 28
                kind: "plain"
                text: "Remove the done ones"
                onClicked: Todo.clearDone()
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 1
            contentHeight: todo.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: todo
                width: parent.width
                spacing: 0

                Repeater {
                    model: Rows {
                        of: Todo.list
                    }

                    Item {
                        id: task

                        required property int index
                        readonly property var what: Todo.list[index] ?? { text: "", done: false, due: 0 }

                        Layout.fillWidth: true
                        implicitHeight: 34

                        HoverHandler {
                            id: near
                        }

                        RowLayout {
                            anchors.fill: parent
                            spacing: Appearance.padding.small

                            IconButton {
                                implicitHeight: 30
                                icon: task.what.done ? "check_circle" : "radio_button_unchecked"
                                iconSize: Appearance.font.large
                                iconColor: task.what.done ? Theme.primary : Theme.overSurfaceVariant
                                fill: task.what.done ? 1 : 0
                                onClicked: Todo.toggle(task.index)
                            }
                            TextInput {
                                Layout.fillWidth: true
                                text: task.what.text
                                clip: true
                                color: task.what.done ? Theme.outline : Theme.overSurface
                                font.family: Appearance.font.family
                                font.pixelSize: Appearance.font.normal
                                font.strikeout: task.what.done
                                selectionColor: Theme.primaryContainer
                                onActiveFocusChanged: ScreenKeyboard.follow(activeFocus)
                                onEditingFinished: {
                                    if (text !== task.what.text)
                                        Todo.change(task.index, text);
                                }
                            }
                            StyledText {
                                visible: task.what.due > 0 && !task.what.done
                                text: task.what.due ? When.describe(task.what.due).replace(/, 0:00$/, "") : ""
                                font.pixelSize: Appearance.font.small
                                color: task.what.due < clock.date.getTime() ? Theme.error : Theme.overSurfaceVariant
                            }
                            IconButton {
                                visible: near.hovered
                                implicitHeight: 28
                                icon: "close"
                                iconSize: Appearance.font.normal
                                onClicked: Todo.remove(task.index)
                            }
                        }
                    }
                }
            }
        }

        StyledTextField {
            Layout.fillWidth: true
            placeholderText: "Buy milk, pay the rent on friday 9:00…"
            onAccepted: {
                Todo.add(text);
                clear();
            }
        }
    }

    function sameDay(utc: real, local: real): bool {
        const a = new Date(utc), b = new Date(local);
        return a.getUTCFullYear() === b.getFullYear() && a.getUTCMonth() === b.getMonth() && a.getUTCDate() === b.getDate();
    }
}
