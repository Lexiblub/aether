import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config

/** How full the battery was in the last day or week. UPower writes that down anyway, this only draws it. */
ColumnLayout {
    id: root

    property bool week: false
    readonly property int seconds: week ? 7 * 86400 : 86400
    readonly property int columns: 168              // every hour of a week, or about 9 minutes of a day
    property real now: Date.now() / 1000

    property var levels: []                         // percent for each column, null while the laptop was off
    property var plugged: []
    property string since: ""                       // "35% in 2 h 10 min, since 14:20"
    readonly property bool known: levels.some(l => l !== null)

    spacing: Appearance.padding.small
    onWeekChanged: reader.running = true

    /** [time, percent, state] of one battery, any order. A state of 0 says that the laptop just started. */
    function digest(batteries): void {
        now = Date.now() / 1000;
        const step = seconds / (columns - 1);
        const all = batteries.map(list => {
            const sorted = [...list].sort((a, b) => a[0] - b[0]);
            const out = [];
            let next = 0, last = null;
            for (let i = 0; i < columns; i++) {
                const until = now - seconds + i * step;
                while (next < sorted.length && sorted[next][0] <= until + step / 2) {
                    last = sorted[next][2] === 0 ? null : sorted[next];
                    next++;
                }
                out.push(last);
            }
            return { sorted, out };
        }).filter(b => b.out.some(v => v));
        // Two batteries count as one
        levels = !all.length ? [] : all[0].out.map((v, i) => {
            const there = all.map(b => b.out[i]).filter(v => v);
            return there.length ? there.reduce((a, v) => a + v[1], 0) / there.length : null;
        });
        plugged = !all.length ? [] : all[0].out.map(v => v !== null && v[2] !== 2);     // 2 = it gets emptier

        const points = (all[0]?.sorted ?? []).filter(v => v[2] !== 0);
        let start = points.length;
        while (start > 0 && points[start - 1][2] === 2)
            start--;
        const first = points[start], end = points[points.length - 1];
        const minutes = first ? Math.round((now - first[0]) / 60) : 0;
        since = first && first !== end && first[1] - end[1] >= 1 ? `${Math.round(first[1] - end[1])}% used in ${minutes >= 60 ? `${Math.floor(minutes / 60)} h ` : ""}${minutes % 60} min, since ${clock(first[0])}` : "";
    }

    function clock(at: real): string {
        return Qt.formatTime(new Date(at * 1000), Config.bar.clock24h ? "hh:mm" : "h:mm ap");
    }

    Process {
        id: reader
        running: true
        command: ["sh", "-c", `
            for d in $(busctl --json=short call org.freedesktop.UPower /org/freedesktop/UPower org.freedesktop.UPower EnumerateDevices | grep -o '/[^"]*/battery_[^"]*'); do
                busctl get-property org.freedesktop.UPower "$d" org.freedesktop.UPower.Device PowerSupply | grep -q true || continue
                busctl --json=short call org.freedesktop.UPower "$d" org.freedesktop.UPower.Device GetHistory suu charge "$1" 400
            done`, "sh", `${root.seconds}`]
        stdout: StdioCollector {
            onStreamFinished: {
                const batteries = [];
                for (const line of text.split("\n")) {
                    try {
                        batteries.push(JSON.parse(line).data[0]);
                    } catch (e) {}
                }
                root.digest(batteries);
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: root.since || (root.known ? "" : "Nothing written down yet")
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
        Repeater {
            model: ["Day", "Week"]

            TextButton {
                required property string modelData
                required property int index
                implicitHeight: 26
                kind: root.week === (index === 1) ? "tonal" : "plain"
                text: modelData
                onClicked: root.week = index === 1
            }
        }
    }

    Chart {
        id: chart
        Layout.fillWidth: true
        Layout.topMargin: 10            // for the value under the pointer
        visible: root.known
        implicitHeight: 90
        length: root.columns
        highest: 100
        values: root.levels
        strip: root.plugged
        format: v => `${Math.round(v)}%`
        when: i => {
            const at = new Date((root.now - root.seconds + i * root.seconds / (root.columns - 1)) * 1000);
            return `${root.week ? `${Qt.formatDate(at, "ddd")} ` : ""}${root.clock(at.getTime() / 1000)}`;
        }

        // Half full
        Rectangle {
            y: chart.height / 2
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.outlineVariant, 0.5)
        }
    }

    Item {
        // Full hours, or midnights
        id: hours
        readonly property int every: root.week ? 86400 : 6 * 3600
        readonly property var marks: {
            const midnight = new Date(root.now * 1000);
            midnight.setHours(0, 0, 0, 0);
            const out = [];
            for (let at = midnight.getTime() / 1000 + 86400; at > root.now - root.seconds; at -= every)
                if (at < root.now)
                    out.push(at);
            return out;
        }
        Layout.fillWidth: true
        Layout.topMargin: 3
        visible: root.known
        implicitHeight: 14

        Repeater {
            model: hours.marks

            StyledText {
                required property var modelData
                readonly property real at: hours.width * (1 - (root.now - modelData) / root.seconds)
                x: root.week ? at + 4 : at - width / 2
                visible: x >= 0 && x + width <= hours.width
                text: root.week ? Qt.formatDate(new Date((modelData + 43200) * 1000), "ddd") : root.clock(modelData)
                font.pixelSize: Appearance.font.small - 1
                color: Theme.overSurfaceVariant
            }
        }
    }

    RowLayout {
        visible: root.plugged.includes(true)
        spacing: Appearance.padding.small

        Rectangle {
            implicitWidth: 14
            implicitHeight: 3
            radius: 1.5
            color: Theme.tertiary
        }
        StyledText {
            text: "Plugged in"
            font.pixelSize: Appearance.font.small - 1
            color: Theme.overSurfaceVariant
        }
    }
}
