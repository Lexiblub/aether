pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Qt.labs.folderlistmodel
import QtQuick
import qs.config

/** Switches the touchpad off and on, by hand or while a mouse is connected. */
Singleton {
    id: root

    property list<string> names: []     // how Hyprland calls the touchpads
    property bool mouse: false          // one is connected
    readonly property bool available: names.length > 0

    property var manual: undefined      // you switched it. Counts until a mouse comes or goes
    onMouseChanged: manual = undefined
    readonly property bool on: !Modes.cleaning && (manual ?? !(Config.input.touchpadOffWithMouse && mouse))
    onOnChanged: apply()

    function toggle(): void {
        manual = !on;
        Indicator.say(on ? "touchpad_mouse" : "touchpad_mouse_off", on ? "Touchpad on" : "Touchpad off");
    }

    function apply(): void {
        for (const name of names)
            Hypr.run(`hl.device({ name = ${Hypr.lua(name)}, enabled = ${on} })`, null);
    }

    Component.onCompleted: look()

    function look(): void {
        reader.running = true;
    }

    Process {
        // The kernel knows what each device is. A mouse of your own comes by USB (3) or Bluetooth (5)
        id: reader
        command: ["cat", "/proc/bus/input/devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const pads = [];
                let mouse = false;
                for (const part of text.split("\n\n")) {
                    const name = part.match(/^N: Name="(.*)"$/m)?.[1] ?? "";
                    const what = parseInt(part.match(/^B: PROP=([0-9a-f]+)$/m)?.[1] ?? "0", 16);
                    const pointer = /^H: Handlers=.*\bmouse\d/m.test(part);
                    const stick = !!(what & 32);
                    if (pointer && !stick && ((what & 1) && /^B: ABS=.*[1-9a-f]/m.test(part) && !(what & 2) || /touchpad|trackpad/i.test(name)))
                        pads.push(name);
                    else if (pointer && !stick && !(what & 2) && /^I: Bus=000[35]/m.test(part) && /^B: REL=.*[1-9a-f]/m.test(part))
                        mouse = true;
                }
                root.mouse = mouse;
                Hypr.json("devices", d => {
                    const plain = name => name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
                    const wanted = pads.map(plain);
                    root.names = (d.mice ?? []).map(m => m.name).filter(n => wanted.includes(plain(n).replace(/-\d$/, "")) || wanted.includes(plain(n)));
                    if (!root.on)
                        root.apply();
                });
            }
        }
    }

    FolderListModel {
        // Says when something is plugged in, without looking again and again
        folder: Config.input.touchpadOffWithMouse ? "file:///dev/input" : ""
        nameFilters: ["event*"]
        showDirs: false
        onCountChanged: soon.restart()
    }

    Timer {
        id: soon
        interval: 1200
        onTriggered: root.look()
    }

    Connections {
        target: Hyprland
        enabled: !root.on
        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                root.apply();
        }
    }
}
