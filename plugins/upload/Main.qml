import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Nothing leaves the laptop before you ask for it. upload.sh does the work. */
Scope {
    id: root

    readonly property string service: Plugins.option("upload", "service", "day")
    readonly property string stays: ({ hour: "for an hour", day: "for a day", days3: "for three days", stay: "for good", "0x0": "for a month or longer", own: "where your command puts it" })[service]
    readonly property var engines: ({ google: "https://lens.google.com/uploadbyurl?url=", yandex: "https://yandex.com/images/search?rpt=imageview&url=", bing: "https://www.bing.com/images/search?view=detailv2&iss=sbi&q=imgurl:", tineye: "https://tineye.com/search?url=" })

    function share(file: string, temporary: bool): void {
        send(file, service, false, temporary);
    }
    /** What is on this picture? It goes to a place that forgets it after an hour, and the search engine gets the link. */
    function search(file: string, temporary: bool): void {
        send(file, "hour", true, temporary);
    }

    function send(file: string, where: string, search: bool, temporary: bool): void {
        if (sender.running)
            return Indicator.say("hourglass", "One at a time");
        sender.search = search;
        sender.leftover = temporary ? file : "";
        sender.command = [Plugins.path("upload", "upload.sh"), where, file, Plugins.option("upload", "command", "")];
        sender.running = true;
        Indicator.say(search ? "image_search" : "cloud_upload", search ? "Searching…" : "Uploading…");
    }
    Process {
        id: sender
        property bool search: false
        property string leftover            // a picture that nobody needs afterwards
        stdout: StdioCollector {
            id: link
        }
        stderr: StdioCollector {
            id: trouble
        }
        onExited: code => {
            const address = link.text.trim();
            if (leftover)
                Quickshell.execDetached(["rm", "-f", "--", leftover]);
            if (code !== 0 || !address)
                return root.say("That did not work", trouble.text.trim().split("\n").pop().replace(/^curl: \(\d+\) /, ""), "");
            if (search)
                return Apps.openWith(root.engines[Plugins.option("upload", "engine", "google")] + encodeURIComponent(address));
            Apps.copy(address);
            root.say("Copied the link", `${address}\nEverybody who knows it can see the file, ${root.stays}`, address);
        }
    }

    function say(title: string, text: string, link: string): void {
        note.createObject(root, { title, text, link });
    }
    Component {
        id: note
        Process {
            id: one
            property string title
            property string text
            property string link
            running: true
            command: ["notify-send", "--app-name=Share by link", "--icon=emblem-web", ...(link ? ["--action=open=Open", "--action=code=QR code"] : []), "--", title, text]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "open")
                        Apps.openWith(one.link);
                    else if (text.trim() === "code")
                        Visibilities.open("qr", one.link);
                }
            }
            onExited: destroy()
        }
    }

    // A picture of a part of the screen, in a file that goes away again
    function choose(then): void {
        Capture.choosePicture(1600, then);
    }

    readonly property var actions: [
        { id: "uploadPart", name: "Share a part of the screen by link", desc: `Everybody with the link can see it, ${stays}`, symbol: "add_link", words: "upload screenshot imgur catbox", run: () => choose(file => share(file, true)) },
        { id: "searchPart", name: "Search the web with a part of the screen", desc: "What is this?", symbol: "image_search", words: "google lens reverse picture image", run: () => choose(file => search(file, true)) }
    ]
    function forFile(path: string): var {
        if (path.endsWith("/"))
            return [];
        return [
            { name: "Share it by link", desc: `Uploads it. Everybody with the link can see it, ${stays}`, symbol: "add_link", run: () => share(path, false) },
            ...(/\.(png|jpe?g|webp|gif|bmp)$/i.test(path) ? [{ name: "Search the web with it", desc: "Uploads it for an hour", symbol: "image_search", run: () => search(path, false) }] : [])
        ];
    }
}
