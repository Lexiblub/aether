import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The appointments of the next days. */
ColumnLayout {
    id: root
    property var entry: ({})

    readonly property var events: {
        Agenda.version;
        const now = clock.date.getTime();
        return Agenda.between(now, now + 14 * 864e5).filter(e => e.end > now).slice(0, 5);
    }

    function day(at: real): string {
        const midnight = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
        const days = Math.round((midnight(new Date(at)) - midnight(clock.date)) / 864e5);
        return days <= 0 ? "Today" : days === 1 ? "Tomorrow" : Qt.formatDate(new Date(at), "ddd, d MMM");
    }

    spacing: Appearance.padding.small
    Component.onCompleted: Agenda.refresh()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    StyledText {
        text: root.events.length ? "Next" : "Nothing planned"
        font.weight: 600
        color: Theme.primary
        Layout.preferredWidth: 260
    }
    Repeater {
        model: root.events

        RowLayout {
            id: row
            required property var modelData
            spacing: Appearance.padding.normal

            Rectangle {
                implicitWidth: 4
                implicitHeight: texts.implicitHeight
                radius: 2
                color: Agenda.colorOf(row.modelData.color)
            }
            ColumnLayout {
                id: texts
                spacing: 0
                StyledText {
                    Layout.preferredWidth: 240
                    text: row.modelData.summary || "Appointment"
                }
                StyledText {
                    text: `${root.day(row.modelData.start)}${row.modelData.allDay ? "" : `, ${Qt.formatTime(new Date(row.modelData.start), "HH:mm")}`}`
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }
    }
}
