pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/** Programs that Aether can do more with, and whether they are there. See scripts/extras.sh. */
Singleton {
    id: root

    property var list: []     // { state: there | missing | aur, packages, name, text, symbol, extension }
    readonly property var missing: list.filter(e => e.state !== "there")

    function look(): void {
        reader.running = true;
    }

    /** Opens a terminal, where pacman asks for the password. "all" is a name, too. */
    function install(name: string): void {
        Apps.terminal([`${Paths.scripts}/extras.sh`, "install", name], true);
    }

    /** What is missing for an extension, or null. */
    function missingFor(extension: string): var {
        return missing.find(e => e.extension === extension) ?? null;
    }

    Process {
        id: reader
        command: [`${Paths.scripts}/extras.sh`, "list"]
        stdout: StdioCollector {
            onStreamFinished: root.list = text.split("\n").filter(l => l).map(l => {
                const [state, packages, name, about, symbol, extension] = l.split("\t");
                return { state, packages, name, text: about, symbol, extension };
            })
        }
    }
}
