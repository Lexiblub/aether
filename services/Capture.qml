pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils
import "../utils/Qr.js" as Qr

/**
 * Takes something from the screen: a picture, its text, a QR code, a color, a video.
 *
 * begin() takes a still picture of every screen and shows it on top, so that menus and
 * moving things hold still while you choose a part. Everything stays on this laptop.
 */
Singleton {
    id: root

    readonly property var modes: [
        { id: "picture", name: "Picture", icon: "photo_camera" },
        { id: "text", name: "Text", icon: "text_select_start", needs: "tesseract" },
        { id: "code", name: "QR code", icon: "qr_code_scanner", needs: "zbarimg" },
        { id: "color", name: "Color", icon: "colorize" },
        { id: "pin", name: "Pin", icon: "keep" },
        { id: "record", name: "Video", icon: "videocam" },
        { id: "long", name: "Long", icon: "swipe_vertical", needs: "perl" },
        { id: "measure", name: "Measure", icon: "straighten" }
    ]
    property string mode: "picture"
    property int delay: 0               // seconds, for the next one only
    property int countdown: 0

    // The still pictures: { screen: file }. Empty while there are none.
    property var pictures: ({})
    readonly property string place: `${Paths.runtime}/aether-capture`

    // Pictures that stay on top of the windows: { id, file, x, y, width, height }
    property var pins: []
    property string editing: ""         // the picture that is open in the editor
    property bool drawing: false        // drawing on the screen itself
    property bool light: false          // a bright frame around the screen, for video calls

    property var tools: ({})            // which of the optional programs there are

    // ----- choose a part -----

    function begin(what: string): void {
        if (longPart)
            return endLong(true);
        if (Visibilities.current === "capture" || counting.running)
            return cancel();
        mode = what || "picture";
        freeze();
    }

    /** Takes the still pictures now, or after the delay. */
    function freeze(): void {
        Visibilities.close("capture");
        pictures = {};
        countdown = delay;
        if (delay > 0) {
            Indicator.say("timer", `${countdown}`);
            counting.start();
        } else {
            Windows.refresh();
            still.running = true;
        }
    }

    /** Lets you choose a part of the screen, and gives the text on it to that function. */
    property var forWhom: null
    function readText(done): void {
        begin("text");
        forWhom = done;
    }

    /** Lets you choose a part, and gives { screen, x, y, w, h } to that function, or null. */
    function choosePart(done): void {
        begin("part");
        forWhom = done;
    }

    /** Lets you choose a part, and gives a picture of it to that function, not larger than that. */
    property int largest: 0
    function choosePicture(largest: int, done): void {
        begin("give");
        root.largest = largest;
        forWhom = done;
    }

    function cancel(): void {
        const whom = mode === "part" ? forWhom : null;
        counting.stop();
        delay = 0;
        forWhom = null;
        Visibilities.close("capture");
        if (whom)
            whom(null);
    }

    Timer {
        id: counting
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown--;
            if (root.countdown > 0)
                return Indicator.say("timer", `${root.countdown}`);
            stop();
            root.delay = 0;
            Indicator.visible = false;
            gone.start();
        }
    }

    Timer {
        // The number has to be off the screen
        id: gone
        interval: 120
        onTriggered: root.freeze()
    }

    Process {
        id: still
        property int count: 0
        readonly property list<string> screens: [...Quickshell.screens].map(s => s.name)
        // Uncompressed: it is only here for a moment, and in memory
        command: ["sh", "-c", `
            mkdir -p -m 700 "$1" "$2"; cd "$1" || exit
            rm -f still-*.ppm
            pointer=$3 number=$4; shift 4
            for screen; do grim $pointer -t ppm -o "$screen" "still-$number-$screen.ppm" & done
            wait
            for tool in tesseract zbarimg gpu-screen-recorder wf-recorder perl; do command -v $tool; done`, "sh",
            root.place, Paths.expandHome(Config.capture.folder), Config.capture.pointer ? "-c" : "", `${count}`, ...screens]
        onStarted: count++
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const path of text.split("\n").filter(l => l))
                    found[path.split("/").pop()] = true;
                root.tools = found;
            }
        }
        onExited: {
            const found = {};
            for (const name of screens)
                found[name] = `${root.place}/still-${count - 1}-${name}.ppm`;
            root.pictures = found;
            Visibilities.open("capture", "");
        }
    }

    // ----- a long picture of something that scrolls -----

    property string longPart: ""        // "x,y wxh" while it is taken
    property int longHigh: 0            // how long it is by now
    property bool longLost: false       // scrolled too far at once

    function beginLong(part: string): void {
        longHigh = 0;
        longLost = false;
        longPart = part;
        longPicture.file = nameFor(Config.capture.folder, "Long", "png");
        longPicture.running = true;
    }

    function endLong(keep: bool): void {
        longPicture.write(keep ? "done\n" : "stop\n");
    }

    Process {
        id: longPicture
        property string file
        command: ["perl", `${Paths.scripts}/long-picture.pl`, root.longPart, file]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                root.longLost = line === "lost";
                if (line.startsWith("high "))
                    root.longHigh = parseInt(line.slice(5));
            }
        }
        onExited: code => {
            root.longPart = "";
            if (code === 0)
                root.keep(file);
            else if (code !== 3)
                Indicator.say("error", "The long picture did not work");
        }
    }

    // ----- what happens with it -----

    function nameFor(folder: string, start: string, end: string): string {
        return `${Paths.expandHome(folder)}/${start}_${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")}.${end}`;
    }

    /** A new picture is in this file: copy it, and tell about it. */
    function keep(file: string): void {
        const edit = Config.capture.edit;
        Hooks.fire("screenshot", file);
        Quickshell.execDetached(["sh", "-c", 'chmod 600 -- "$1"; [ "$2" ] && wl-copy -t image/png < "$1"', "sh", file, Config.capture.copy ? "1" : ""]);
        if (edit)
            editing = file;
        else
            tell.createObject(root, { file });
    }

    Component {
        id: tell

        Process {
            id: said
            property string file

            running: true
            command: ["notify-send", "--app-name=Aether", `--icon=${file}`, "--action=default=Edit", "--action=edit=Edit", "--action=pin=Pin", "--action=folder=Folder", "--action=delete=Delete", "--",
                "Screenshot", Config.capture.copy ? "Copied, and saved in the folder" : `Saved as ${file.split("/").pop()}`]
            stdout: StdioCollector {
                onStreamFinished: {
                    const what = text.trim();
                    if (what === "edit" || what === "default")
                        root.editing = said.file;
                    else if (what === "pin")
                        root.pin(said.file, -1, -1, 0, 0);
                    else if (what === "folder")
                        root.showInFolder(said.file);
                    else if (what === "delete")
                        Quickshell.execDetached(["sh", "-c", 'gio trash -- "$1" 2>/dev/null || rm -f -- "$1"', "sh", said.file]);
                }
            }
            onExited: destroy()
        }
    }

    function showInFolder(file: string): void {
        // File managers that know how select the file as well
        Quickshell.execDetached(["sh", "-c", 'gdbus call --session --dest org.freedesktop.FileManager1 --object-path /org/freedesktop/FileManager1 --method org.freedesktop.FileManager1.ShowItems "[\'$2\']" "" >/dev/null 2>&1 || xdg-open "$(dirname "$1")"', "sh", file, Paths.url(file)]);
    }

    /** The whole screen at once, without asking which part. */
    function screen(): void {
        straight.start(["-o", Windows.screen?.name ?? ""]);
    }

    /** The window in use. */
    function window(): void {
        Hypr.json("activewindow", w => {
            if (w.size)
                straight.start(["-g", `${w.at[0]},${w.at[1]} ${w.size[0]}x${w.size[1]}`]);
        });
    }

    Process {
        id: straight
        property string file
        function start(which): void {
            file = root.nameFor(Config.capture.folder, "Screenshot", "png");
            command = ["sh", "-c", 'mkdir -p -m 700 -- "$(dirname "$1")"; file=$1; shift; exec grim "$@" "$file"', "sh", file, ...(Config.capture.pointer ? ["-c"] : []), ...which];
            running = true;
        }
        onExited: code => {
            if (code === 0)
                root.keep(file);
        }
    }

    /** Reads what is on a picture: "text" or "code". */
    function read(kind: string, file: string): void {
        if (kind === "text")
            Indicator.say("text_select_start", "Reading…");
        reader.createObject(root, { kind, file });
    }

    Component {
        id: reader

        Process {
            id: job
            property string kind
            property string file

            running: true
            command: [`${Paths.scripts}/read-picture.sh`, kind, file, Config.capture.languages]
            stdout: StdioCollector {
                onStreamFinished: root.found(job.kind, text.trim())
            }
            onExited: destroy()
        }
    }

    function found(kind: string, text: string): void {
        if (!text)
            return Indicator.say(kind === "text" ? "text_select_start" : "qr_code_scanner", kind === "text" ? "No text there" : "No code there");
        const done = forWhom;
        forWhom = null;
        if (done && kind === "text")
            return done(text);
        Apps.copy(text);
        const link = text.match(/^(https?:\/\/\S+)$/);
        const wifi = kind === "code" && Qr.wifiFrom(text) !== null;
        answer.createObject(root, { text, title: kind === "text" ? "Text copied" : wifi ? "A Wi-Fi network" : "Code copied",
            action: link ? "Open" : wifi ? "Connect" : kind === "text" ? "Search" : "" });
    }

    Component {
        id: answer

        Process {
            id: note
            property string text
            property string title
            property string action

            running: true
            command: ["notify-send", "--app-name=Aether", "--icon=edit-paste", ...(action ? [`--action=go=${action}`] : []), "--", title,
                action === "Connect" ? Qr.wifiFrom(text).ssid : text.slice(0, 300)]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (this.text.trim() !== "go")
                        return;
                    if (note.action === "Connect")
                        Network.connect(Qr.wifiFrom(note.text).ssid, Qr.wifiFrom(note.text).password);
                    else
                        Apps.openWith(note.action === "Open" ? note.text : Config.launcher.searchUrl + encodeURIComponent(note.text.slice(0, 300)));
                }
            }
            onExited: destroy()
        }
    }

    // ----- colors -----

    // The last ones, the newest first
    readonly property var colors: memory.value.colors

    /** A color the way you want it: "hex", "rgb", "hsl"... */
    function format(color: color): string {
        const n = v => Math.round(v * 255);
        switch (Config.capture.colorFormat) {
        case "rgb": return `rgb(${n(color.r)}, ${n(color.g)}, ${n(color.b)})`;
        case "hsl": return `hsl(${Math.round(Math.max(0, color.hslHue) * 360)}, ${Math.round(color.hslSaturation * 100)}%, ${Math.round(color.hslLightness * 100)}%)`;
        case "bare": return color.toString().slice(1);
        }
        return color.toString();
    }

    function pick(color: color): void {
        const code = color.toString();
        memory.save({ colors: [code, ...colors.filter(c => c !== code)].slice(0, 24) });
        Apps.copy(format(color));
        Indicator.show({ icon: "colorize", text: format(color), swatch: code });
    }

    function forgetColors(): void {
        memory.save({ colors: [] });
    }

    StateFile {
        id: memory
        name: "colors"
        value: ({ colors: [] })
    }

    // ----- pins -----

    property int pinned: 0

    /** Keeps a picture on top of the windows. x and y -1: somewhere in the middle. */
    function pin(file: string, x: real, y: real, width: real, height: real): void {
        pins = [...pins, { id: ++pinned, file, x, y, width, height }];
    }

    function unpin(id: int): void {
        pins = pins.filter(p => p.id !== id);
    }

    /** What is on the clipboard, if it is a picture. */
    function fromClipboard(done): void {
        pasted.createObject(root, { done, file: `${place}/pasted-${Date.now()}.png` });
    }

    Component {
        id: pasted

        Process {
            property var done
            property string file

            running: true
            command: ["sh", "-c", 'mkdir -p -m 700 -- "$(dirname "$1")"; wl-paste --list-types | grep -q "^image/" && wl-paste --type "$(wl-paste --list-types | grep -m1 "^image/")" > "$1" && [ -s "$1" ]', "sh", file]
            onExited: code => {
                if (code === 0)
                    done(file);
                else
                    Indicator.say("image_not_supported", "There is no picture on the clipboard");
                destroy();
            }
        }
    }
}
