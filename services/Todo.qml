pragma Singleton
import Quickshell
import QtQuick
import qs.config
import qs.utils
import "../utils/When.js" as When

/** Things to do, in a plain Markdown file that any other app can read and change, too. */
Singleton {
    id: root

    // { text, done, due (milliseconds or 0) }
    property list<var> list: []
    readonly property int open: list.filter(t => !t.done).length

    readonly property string path: Paths.expandHome(Config.todo.file)

    /** "pay the rent on friday 9:00": the time becomes a reminder. */
    function add(text: string): void {
        const t = When.parse(text);
        const what = t && t.label ? t.label : text.trim();
        if (!what)
            return;
        const due = t && t.label && !t.days.length ? t.at : 0;
        if (!fresh())
            return;
        write([...list, { text: what, done: false, due }]);
        if (due && !t.day)
            Timers.add({ kind: "reminder", label: what, at: due });
    }

    function toggle(index: int): void {
        const n = place(index);
        if (n >= 0)
            write(list.map((t, i) => i === n ? Object.assign({}, t, { done: !t.done }) : t));
    }

    function change(index: int, text: string): void {
        const n = place(index);
        if (n >= 0)
            write(text.trim() ? list.map((t, i) => i === n ? Object.assign({}, t, { text: text.trim() }) : t) : list.filter((t, i) => i !== n));
    }

    function remove(index: int): void {
        const n = place(index);
        if (n >= 0)
            write(list.filter((t, i) => i !== n));
    }

    function clearDone(): void {
        if (fresh())
            write(list.filter(t => !t.done));
    }

    // ----- the file -----

    /** Reads the file again, because another app may have changed it. */
    function fresh(): bool {
        const text = file.now();
        if (text === null)
            return false;
        read(text);
        return true;
    }

    /** Where the task is now that was at this place. */
    function place(index: int): int {
        const task = JSON.stringify(list[index]);
        return fresh() ? list.findIndex(t => JSON.stringify(t) === task) : -1;
    }

    function read(text: string): void {
        const tasks = [], rest = [];
        for (const line of text.split("\n")) {
            const m = line.match(/^\s*[-*] \[([ xX])\] (.*?)(?: @(\d{4})-(\d\d)-(\d\d)(?: (\d\d):(\d\d))?)?\s*$/);
            if (m)
                tasks.push({ text: m[2], done: m[1] !== " ", due: m[3] ? new Date(+m[3], m[4] - 1, +m[5], +(m[6] || 0), +(m[7] || 0)).getTime() : 0 });
            else
                rest.push(line);
        }
        while (rest.length && !rest[rest.length - 1])
            rest.pop();
        others = text === "" ? ["# To do", ""] : rest.length ? [...rest, ""] : [];
        if (JSON.stringify(tasks) !== JSON.stringify(list))
            list = tasks;
    }

    function write(next): void {
        const two = n => String(n).padStart(2, "0");
        const date = ms => {
            const d = new Date(ms);
            return `@${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())}${d.getHours() || d.getMinutes() ? ` ${two(d.getHours())}:${two(d.getMinutes())}` : ""}`;
        };
        list = next;
        const lines = next.map(t => `- [${t.done ? "x" : " "}] ${t.text}${t.due ? ` ${date(t.due)}` : ""}`);
        // Everything in the file that is not a task stays where it is, at the top
        file.setText([...others, ...lines].join("\n") + "\n");
    }

    property var others: ["# To do", ""]

    SafeFile {
        id: file
        path: root.path
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.read(text())
    }
}
