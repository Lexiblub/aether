pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/** A program wants to see your screen: asks you what it may see. scripts/share-picker.sh waits for the answer. */
Singleton {
    id: root

    property string folder: ""              // the question, "" = there is none
    property bool remember: false           // it may see the same again without asking

    // { id, app, title, address } and { id, name }, as the portal knows them
    property var windows: []
    property var workspaces: []

    function ask(folder: string, remember: string): string {
        if (!/^aether-share\.\w+$/.test(folder.slice(Paths.runtime.length + 1)) || !folder.startsWith(Paths.runtime))
            return "no";
        answer("");
        root.folder = folder;
        root.remember = remember === "1";
        windows = windowList.text().split("[HA>]").map(line => line.match(/^(\d+)\[HC>\]([\s\S]*?)\[HT>\]([\s\S]*)\[HE>\](\d+)$/)).filter(m => m)
            .map(m => ({ id: m[1], app: m[2], title: m[3], address: `0x${parseInt(m[4]).toString(16)}` }));
        workspaces = places(workspaceList.text());
        Windows.refresh(null);          // for the pictures of them
        Visibilities.open("sharing", "");
        if (Visibilities.current === "sharing")
            return `${Quickshell.processId}`;
        root.folder = "";
        return "locked";
    }

    // Nobody would answer any more
    Component.onDestruction: answer("")

    /** Such as "3:web:12;". The first number is how many bytes the name has, as it may contain anything. */
    function places(text: string): var {
        const found = [];
        while (text) {
            const start = text.match(/^(\d+):/);
            if (!start)
                break;
            let at = start[0].length, bytes = parseInt(start[1]);
            const from = at;
            while (bytes > 0 && at < text.length) {
                const letter = String.fromCodePoint(text.codePointAt(at));
                bytes -= encodeURIComponent(letter).replace(/%../g, "x").length;
                at += letter.length;
            }
            const end = text.slice(at).match(/^:(\d+);/);
            if (!end)
                break;
            found.push({ id: end[1], name: text.slice(from, at) });
            text = text.slice(at + end[0].length);
        }
        return found;
    }

    /** What it may see, such as "screen:eDP-1". "" = nothing. */
    function answer(what: string): void {
        if (!folder)
            return;
        Quickshell.execDetached(["timeout", "2", "sh", "-c", '[ -p "$1" ] && printf "%s\\n" "$2" > "$1"', "sh", `${folder}/answer`, what ? `[SELECTION]${remember ? "r" : ""}/${what}` : "nothing"]);
        folder = "";
        Visibilities.close("sharing");
    }

    /** Lets you drag over the part that may be seen. */
    function choosePart(): void {
        const kept = folder;
        folder = "";            // closing the panel is no answer this time
        Visibilities.close("sharing");
        Capture.choosePart(part => {
            folder = kept;
            if (part)
                answer(`region:${part.screen}@${part.x},${part.y},${part.w},${part.h}`);
            else
                Visibilities.open("sharing", "");
        });
    }

    FileView {
        id: windowList
        path: root.folder ? `${root.folder}/windows` : ""
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: workspaceList
        path: root.folder ? `${root.folder}/workspaces` : ""
        blockLoading: true
        printErrors: false
    }
}
