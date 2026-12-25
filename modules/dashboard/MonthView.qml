import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** A month. Days with appointments have dots, the wheel turns the pages. */
ColumnLayout {
    id: root

    property date today: new Date()
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)     // its first day
    property real selected: new Date(today.getFullYear(), today.getMonth(), today.getDate()).getTime()

    // The first day in the grid
    readonly property date first: new Date(month.getFullYear(), month.getMonth(), 1 - (month.getDay() - Config.agenda.weekStart + 7) % 7)

    // How many appointments each day has: { midnight: [color...] }
    readonly property var busy: {
        Agenda.version;     // again when they change
        const out = {};
        const end = new Date(first.getFullYear(), first.getMonth(), first.getDate() + 42).getTime();
        for (const e of Agenda.between(first.getTime(), end)) {
            const d = new Date(Math.max(e.start, first.getTime()));
            for (let day = new Date(d.getFullYear(), d.getMonth(), d.getDate()); day.getTime() < Math.max(e.end, e.start + 1); day.setDate(day.getDate() + 1)) {
                const list = out[day.getTime()] = out[day.getTime()] ?? [];
                if (!list.includes(e.color))
                    list.push(e.color);
            }
        }
        return out;
    }

    function turn(by: int): void {
        month = new Date(month.getFullYear(), month.getMonth() + by, 1);
    }

    function goToday(): void {
        month = new Date(today.getFullYear(), today.getMonth(), 1);
        selected = new Date(today.getFullYear(), today.getMonth(), today.getDate()).getTime();
    }

    function weekOf(day): int {
        const thursday = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 3 - (day.getDay() + 6) % 7);
        const january = new Date(thursday.getFullYear(), 0, 4);
        return 1 + Math.round(((thursday - january) / 864e5 - 3 + (january.getDay() + 6) % 7) / 7);
    }

    spacing: 2

    WheelHandler {
        property real turned: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            turned += event.angleDelta.y;
            if (Math.abs(turned) < 120)
                return;
            root.turn(turned > 0 ? -1 : 1);
            turned = 0;
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: Qt.formatDate(root.month, "MMMM yyyy")
            font.weight: 600
            font.pixelSize: Appearance.font.large
            color: Theme.primary
        }
        IconButton {
            visible: root.month.getMonth() !== root.today.getMonth() || root.month.getFullYear() !== root.today.getFullYear()
            icon: "today"
            iconSize: Appearance.font.large
            onClicked: root.goToday()
        }
        IconButton {
            icon: "chevron_left"
            iconSize: Appearance.font.large
            onClicked: root.turn(-1)
        }
        IconButton {
            icon: "chevron_right"
            iconSize: Appearance.font.large
            onClicked: root.turn(1)
        }
    }

    GridLayout {
        id: grid
        Layout.fillWidth: true
        columns: Config.agenda.weekNumbers ? 8 : 7
        columnSpacing: 2
        rowSpacing: 2
        uniformCellWidths: true

        Item {
            visible: Config.agenda.weekNumbers
        }
        Repeater {
            model: 7

            StyledText {
                required property int index
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Qt.locale().dayName((index + Config.agenda.weekStart) % 7, Locale.ShortFormat).slice(0, 2)
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        Repeater {
            model: Config.agenda.weekNumbers ? 48 : 42

            Item {
                id: cell

                required property int index
                readonly property int columns: grid.columns
                readonly property bool number: columns === 8 && index % 8 === 0
                readonly property int offset: columns === 8 ? Math.floor(index / 8) * 7 + (index % 8) - 1 : index
                readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + (number ? offset + 1 : offset))
                readonly property real at: day.getTime()
                readonly property bool isToday: day.toDateString() === root.today.toDateString()
                readonly property bool isSelected: root.selected === at
                readonly property bool here: day.getMonth() === root.month.getMonth()

                Layout.fillWidth: true
                implicitHeight: 36

                StyledText {
                    anchors.centerIn: parent
                    visible: cell.number
                    text: root.weekOf(cell.day)
                    font.pixelSize: Appearance.font.small
                    color: Theme.outline
                }

                StyledRect {
                    anchors.centerIn: parent
                    visible: !cell.number
                    width: 34
                    height: 34
                    radius: 17
                    color: cell.isToday ? Theme.primary : cell.isSelected ? Theme.primaryContainer : "transparent"

                    StyledText {
                        anchors.centerIn: parent
                        text: cell.day.getDate()
                        font.weight: cell.isToday || cell.isSelected ? 700 : 400
                        color: cell.isToday ? Theme.overPrimary : cell.isSelected ? Theme.overPrimaryContainer : cell.here ? Theme.overSurface : Theme.outline
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        spacing: 2

                        Repeater {
                            model: (root.busy[cell.at] ?? []).slice(0, 3)

                            Rectangle {
                                required property int modelData
                                width: 4
                                height: 4
                                radius: 2
                                color: cell.isToday ? Theme.overPrimary : root.colorOf(modelData)
                            }
                        }
                    }

                    StateLayer {
                        onClicked: {
                            root.selected = cell.at;
                            if (!cell.here)
                                root.month = new Date(cell.day.getFullYear(), cell.day.getMonth(), 1);
                        }
                    }
                }
            }
        }
    }

    /** Each calendar has its color. */
    function colorOf(index: int): color {
        return [Theme.primary, Theme.tertiary, Theme.secondary, Theme.error][index % 4];
    }
}
