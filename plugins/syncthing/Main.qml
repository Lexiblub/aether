import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Asks the Syncthing of this laptop while the panel is open, and once when the control center opens. */
Scope {
    id: root

    property var folders: []            // { id, name, path, paused, state, needBytes, globalBytes, errors }
    property var devices: []            // { id, name, paused, on }
    property string problem: ""         // "" | missing | off
    property bool known: false
    readonly property bool shown: Visibilities.current === "syncthing"
    readonly property bool paused: devices.length > 0 && devices.every(d => d.paused)
    readonly property int busy: folders.filter(f => ["syncing", "sync-preparing", "sync-waiting"].includes(f.state)).length
    readonly property int broken: folders.filter(f => f.state === "error" || f.errors > 0).length

    readonly property bool glance: Visibilities.controlcenter
    onGlanceChanged: if (glance)
        look()
    Timer {
        running: root.shown
        interval: 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.look()
    }
    function look(): void {
        if (!looker.running)
            looker.running = true;
    }
    Process {
        id: looker
        command: [Plugins.path("syncthing", "syncthing.sh"), "look"]
        stdout: StdioCollector {
            id: said
        }
        onExited: code => {
            root.known = true;
            root.problem = code === 0 ? "" : code === 127 ? "missing" : "off";
            if (code !== 0)
                return;
            try {
                const all = JSON.parse(said.text);
                root.folders = all.folders;
                root.devices = all.devices;
            } catch (e) {
                root.problem = "off";
            }
        }
    }

    readonly property bool empty: known && folders.length === 0 && devices.length === 0
    readonly property string state: problem === "missing" ? "Not installed" : problem ? "Off" : !known ? "One moment…" : broken ? "Something is wrong" : paused ? "Paused" : busy ? "Syncing" : empty ? "Knows no folders yet" : `Up to date, ${devices.filter(d => d.on).length} of ${devices.length} devices here`

    function run(what: string): void {
        worker.command = what === "start" ? ["systemctl", "--user", "enable", "--now", "syncthing.service"] : [Plugins.path("syncthing", "syncthing.sh"), what];
        worker.running = true;
    }
    Process {
        id: worker
        onExited: code => {
            if (code !== 0)
                Indicator.say("error", "Syncthing did not do that");
            root.look();
        }
    }
    function page(): void {
        pager.running = true;
    }
    Process {
        id: pager
        command: [Plugins.path("syncthing", "syncthing.sh"), "page"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    Apps.openWith(text.trim());
            }
        }
    }

    readonly property var actions: [
        { id: "syncthing", name: "Syncthing", desc: "Are your folders up to date?", symbol: "sync_saved_locally", words: "sync folders devices", run: () => Visibilities.toggle("syncthing", "") }
    ]
    readonly property var tiles: [
        { id: "syncthing", name: "Syncthing", icon: () => broken ? "sync_problem" : paused || problem ? "sync_disabled" : "sync_saved_locally", sub: () => state, on: () => known && !problem && !paused, run: () => Visibilities.open("syncthing", "") }
    ]

    LazyLoader {
        active: root.shown
        SyncthingPanel {
            main: root
        }
    }
}
