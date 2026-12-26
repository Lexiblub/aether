pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/** Keeps others in the network out, but lets in your phone, files that you share, and guests of the hotspot. */
Singleton {
    id: root

    property string name: ""        // "ufw", "firewalld", "rules" of your own, or "" = none
    property bool on: false
    property bool blocks: false     // it is on, and Aether has not let anybody in yet
    readonly property bool busy: worker.running

    function look(): void {
        looker.running = true;
    }

    function turn(on: bool): void {
        Auth.explain(on ? "Aether switches the firewall on." : "Aether switches the firewall off.");
        worker.exec([looker.script, on ? "on" : "off"]);
    }

    function letIn(): void {
        Auth.explain("Aether adds rules to the firewall: for your phone, for files that you share, and for guests of the hotspot.");
        worker.exec([looker.script, "let-in"]);
    }

    Process {
        id: looker
        readonly property string script: `${Paths.scripts}/firewall.sh`
        command: [script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [name, state, open] = text.trim().split(" ");
                root.name = name;
                root.on = state === "on";
                root.blocks = open === "closed";
            }
        }
    }

    Process {
        id: worker
        onExited: root.look()
    }
}
