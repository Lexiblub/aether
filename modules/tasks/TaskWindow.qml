import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The task manager: which programs run, how much they use, and a way to stop them. */
FloatingWindow {
    id: win

    title: "Aether Tasks"
    implicitWidth: 900
    implicitHeight: 680
    color: Theme.surface
    visible: true
    onVisibleChanged: {
        if (!visible)
            Visibilities.close("tasks");
    }

    Component.onCompleted: {
        Procs.watchers++;
        SystemStats.watchers++;
        if (!Tablet.on)         // there, a keyboard would come up
            search.forceActiveFocus();
    }
    Component.onDestruction: {
        Procs.watchers--;
        SystemStats.watchers--;
    }

    property string order: "cpu"        // cpu | mem | name
    property bool together: true        // the processes of an app as one line
    property int chosen: -1
    property bool sure: false           // the button was pressed once

    // Everything that belongs to a window of an app, counted together
    readonly property var rows: {
        const look = search.text.trim().toLowerCase();
        let list = Procs.list;
        // You look for one of them, so they stay apart
        if (look) {
            list = list.filter(p => p.name.toLowerCase().includes(look) || `${p.pid}` === look || (commands[p.pid] ?? "").toLowerCase().includes(look));
        } else if (together) {
            const parents = {}, groups = {};
            for (const p of list)
                parents[p.pid] = p;
            const top = p => {
                // Up to the program that was started by the session, a shell or the launcher
                let at = p;
                for (let i = 0; i < 30; i++) {
                    const up = parents[at.parent];
                    if (!up || up.pid === 1 || /^(systemd|Hyprland|\.?quickshell.*|qs|uwsm|init|login|\(sd-pam\))$/.test(up.name))
                        break;
                    at = up;
                }
                return at;
            };
            for (const p of list) {
                const head = top(p);
                const g = groups[head.pid] = groups[head.pid] ?? { pid: head.pid, name: head.name, cpu: 0, mem: 0, count: 0, state: head.state };
                g.cpu += p.cpu;
                g.mem += p.mem;
                g.count++;
            }
            list = Object.keys(groups).map(k => groups[k]);
        }
        return order === "name" ? [...list].sort((a, b) => a.name.localeCompare(b.name)) : [...list].sort((a, b) => b[order] - a[order] || b.mem - a.mem);
    }
    readonly property var target: rows.find(r => r.pid === chosen) ?? null
    onChosenChanged: sure = false

    // What each one was started with. Only asked for while you search
    property var commands: ({})

    Process {
        id: commandLooker
        command: ["ps", "-eo", "pid=,args=", "-ww"]
        stdout: StdioCollector {
            onStreamFinished: {
                const said = {};
                for (const line of text.split("\n")) {
                    const parts = line.match(/^\s*(\d+)\s+(.*)$/);
                    if (parts)
                        said[parts[1]] = parts[2];
                }
                win.commands = said;
            }
        }
    }
    Timer {
        running: search.text.trim() !== ""
        interval: 4000
        repeat: true
        triggeredOnStart: true
        onTriggered: commandLooker.running = true
    }

    function rate(v: real): string {
        return `${SystemStats.fmtBytes(v)}/s`;
    }
    function percent(v: real): string {
        return `${v < 0.0995 && v > 0 ? (v * 100).toFixed(1) : Math.round(v * 100)}%`;
    }

    component Dot: Rectangle {
        implicitWidth: 8
        implicitHeight: 8
        radius: 4
    }

    Shortcut {
        sequence: "Escape"
        onActivated: search.text ? search.clear() : Visibilities.close("tasks")
    }
    Shortcut {
        sequences: [StandardKey.Find]
        onActivated: search.forceActiveFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.normal

        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: Appearance.padding.normal
            rowSpacing: Appearance.padding.normal
            uniformCellWidths: true

            component Tile: StyledRect {
                id: tile
                property string name
                property string value
                property string more: ""
                property bool two: false        // two lines: the second value belongs to the second one
                property alias chart: chart

                Layout.fillWidth: true
                implicitHeight: 128
                radius: Appearance.rounding.large
                color: Theme.surfaceContainer

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.padding.large
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: tile.name
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Appearance.padding.small

                        Dot {
                            visible: tile.two
                            color: chart.color
                        }
                        StyledText {
                            text: tile.value
                            font.pixelSize: tile.two ? Appearance.font.normal : Appearance.font.large
                            font.weight: 600
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Dot {
                            visible: tile.two
                            color: chart.otherColor
                        }
                        StyledText {
                            text: tile.more
                            font.pixelSize: tile.two ? Appearance.font.normal : Appearance.font.small
                            font.weight: tile.two ? 600 : 400
                            color: tile.two ? Theme.overSurface : Theme.overSurfaceVariant
                        }
                    }
                    Chart {
                        id: chart
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        length: Procs.length
                    }
                }
            }

            Tile {
                name: "Processor"
                value: win.percent(Procs.cpu[Procs.cpu.length - 1] ?? 0)
                more: SystemStats.temp ? `${Math.round(SystemStats.temp)} °C` : ""
                chart.values: Procs.cpu
                chart.highest: 1
                chart.format: win.percent
            }
            Tile {
                name: "Memory"
                value: SystemStats.fmtBytes(SystemStats.memUsed)
                more: `of ${SystemStats.fmtBytes(SystemStats.memTotal)}`
                chart.values: Procs.mem
                chart.highest: 1
                chart.format: win.percent
            }
            Tile {
                two: true
                name: "Network, down and up"
                value: win.rate(Procs.down[Procs.down.length - 1] ?? 0)
                more: win.rate(Procs.up[Procs.up.length - 1] ?? 0)
                chart.values: Procs.down
                chart.others: Procs.up
                chart.highest: 0
                chart.format: win.rate
            }
            Tile {
                two: true
                name: "Disk, read and written"
                value: win.rate(Procs.read[Procs.read.length - 1] ?? 0)
                more: win.rate(Procs.written[Procs.written.length - 1] ?? 0)
                chart.values: Procs.read
                chart.others: Procs.written
                chart.highest: 0
                chart.format: win.rate
            }
        }

        // One bar for each core
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            Layout.fillHeight: false
            spacing: 4

            StyledText {
                text: "Cores"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
                Layout.rightMargin: Appearance.padding.small
            }
            Repeater {
                model: Procs.cores.length

                Rectangle {
                    id: core
                    required property int index
                    readonly property real value: Procs.cores[index] ?? 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.maximumWidth: 60
                    radius: 4
                    color: Theme.surfaceContainerHigh

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(2, parent.height * core.value)
                        radius: 4
                        color: Theme.primary
                    }
                    Hint {
                        text: `Core ${core.index + 1}: ${win.percent(core.value)}`
                    }
                }
            }
            Item {
                Layout.fillWidth: true
            }
            StyledText {
                visible: Procs.gpu >= 0
                text: `Graphics ${Procs.gpu}%`
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            StyledText {
                visible: Procs.swap > 0
                text: `Swap ${win.percent(Procs.swap)}`
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            StyledTextField {
                id: search
                Layout.preferredWidth: 260
                placeholderText: "Search"
            }
            TextButton {
                text: "By app"
                icon: win.together ? "check" : ""
                kind: win.together ? "tonal" : "plain"
                onClicked: win.together = !win.together
            }
            Item {
                Layout.fillWidth: true
            }
            TextButton {
                enabled: win.target !== null
                text: "Stop"
                icon: "stop_circle"
                onClicked: Procs.stop(win.target.pid, false)
                Hint {
                    text: "Asks it to end, so that it can save first"
                }
            }
            TextButton {
                enabled: win.target !== null
                kind: "danger"
                text: win.sure ? "Sure? Click again" : "Force it"
                icon: "bolt"
                onClicked: {
                    if (win.sure) {
                        Procs.stop(win.target.pid, true);
                        win.sure = false;
                    } else {
                        win.sure = true;
                    }
                }
                Hint {
                    text: "Ends it at once. Unsaved work is lost"
                }
            }
        }

        // ----- the list -----
        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Appearance.rounding.large
            color: Theme.surfaceContainerLow

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Appearance.padding.small
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Appearance.padding.normal
                    Layout.rightMargin: Appearance.padding.normal
                    Layout.preferredHeight: 30

                    component Head: StyledText {
                        property string key
                        color: win.order === key ? Theme.primary : Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.small
                        font.weight: win.order === key ? 600 : 400
                        horizontalAlignment: key === "name" ? Text.AlignLeft : Text.AlignRight
                        TapHandler {
                            onTapped: win.order = parent.key
                        }
                    }
                    Head {
                        key: "name"
                        text: "Name"
                        Layout.fillWidth: true
                    }
                    StyledText {
                        text: "PID"
                        color: Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.small
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: 80
                    }
                    Head {
                        key: "cpu"
                        text: "Processor"
                        Layout.preferredWidth: 100
                    }
                    Head {
                        key: "mem"
                        text: "Memory"
                        Layout.preferredWidth: 100
                    }
                }

                ListView {
                    id: listView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}
                    model: win.rows.length

                    StyledText {
                        anchors.centerIn: parent
                        visible: listView.count === 0
                        text: search.text ? "Nothing like that runs" : ""
                        color: Theme.overSurfaceVariant
                    }

                    delegate: Rectangle {
                        id: row

                        required property int index
                        readonly property var info: win.rows[index] ?? ({ pid: 0, name: "", cpu: 0, mem: 0, count: 1 })
                        readonly property bool selected: win.chosen === info.pid

                        width: listView.width
                        height: 34
                        radius: Appearance.rounding.small
                        color: selected ? Theme.primaryContainer : "transparent"

                        StateLayer {
                            onClicked: win.chosen = row.selected ? -1 : row.info.pid
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Appearance.padding.normal
                            anchors.rightMargin: Appearance.padding.normal
                            spacing: Appearance.padding.normal

                            AppIcon {
                                name: Windows.icon(row.info.name)
                                size: Appearance.font.large
                            }
                            StyledText {
                                Layout.fillWidth: !words.visible
                                text: row.info.name + (row.info.count > 1 ? `  (${row.info.count})` : "")
                                color: row.selected ? Theme.overPrimaryContainer : Theme.overSurface
                            }
                            StyledText {
                                id: words
                                visible: search.text.trim() !== "" && text !== ""
                                Layout.fillWidth: true
                                text: win.commands[row.info.pid] ?? ""
                                font.pixelSize: Appearance.font.small
                                color: row.selected ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                            }
                            StyledText {
                                Layout.preferredWidth: 80
                                horizontalAlignment: Text.AlignRight
                                text: row.info.pid
                                font.pixelSize: Appearance.font.small
                                color: Theme.overSurfaceVariant
                            }
                            StyledText {
                                Layout.preferredWidth: 100 - Appearance.padding.normal
                                horizontalAlignment: Text.AlignRight
                                text: row.info.cpu >= 0.0005 ? win.percent(row.info.cpu) : ""
                                color: row.info.cpu > 0.25 ? Theme.error : Theme.overSurface
                            }
                            StyledText {
                                Layout.preferredWidth: 100 - Appearance.padding.normal
                                horizontalAlignment: Text.AlignRight
                                text: SystemStats.fmtBytes(row.info.mem)
                                color: Theme.overSurface
                            }
                        }
                    }
                }
            }
        }
    }
}
