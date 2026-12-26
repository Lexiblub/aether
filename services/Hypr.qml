pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

/** Talks to Hyprland the way hyprctl does, but without starting a program for it. */
Singleton {
    id: root

    readonly property bool available: !!Hyprland.requestSocketPath

    /** Sends a request, such as "j/clients". done(answer) gets the text that comes back. */
    function request(command: string, done): void {
        if (available)
            ask(Hyprland.requestSocketPath, command, done);
    }

    /** The same for a program that belongs to Hyprland, such as hyprsunset. */
    function ask(path: string, command: string, done): void {
        conversation.createObject(root, { path, command, done: done ?? null });
    }

    /** Like request(), for the ones that answer in JSON: "clients", "binds", "monitors all"... */
    function json(what: string, done): void {
        request(`j/${what}`, text => {
            const answer = parse(text);
            if (answer)
                done(answer);
            else
                console.warn(`aether: no answer from Hyprland about ${what}:`, text.slice(0, 200));
        });
    }

    /** Runs Lua inside Hyprland, such as hl.config({ ... }). done(worked) is optional. */
    function run(code: string, done): void {
        request(`eval ${code}`, text => {
            const worked = text.trim() === "ok";
            if (!worked)
                console.warn("aether: Hyprland did not accept", code.slice(0, 200), "->", text.trim());
            if (done)
                done(worked);
        });
    }

    function parse(text: string): var {
        try {
            // For a keyboard that has just appeared, Hyprland writes a word that is no JSON
            return JSON.parse(text.replace(/": none\b/g, '": null'));
        } catch (e) {
            return null;
        }
    }

    function dispatch(code: string): void {
        if (available)
            Hyprland.dispatch(code);
    }

    /** A JavaScript value as Lua source. Safe for text from outside, such as window titles. */
    function lua(value): string {
        if (value === null || value === undefined)
            return "nil";
        if (typeof value === "string")
            return `"${value.replace(/[\\"]/g, "\\$&").replace(/[\x00-\x1f\x7f]/g, c => `\\${String(c.charCodeAt(0)).padStart(3, "0")}`)}"`;
        if (typeof value !== "object")
            return String(value);
        if (Array.isArray(value))
            return `{ ${value.map(v => lua(v)).join(", ")} }`;
        return `{ ${Object.keys(value).filter(k => value[k] !== undefined)
            .map(k => `${/^[a-z_][a-z0-9_]*$/i.test(k) && k !== "end" ? k : `[${lua(k)}]`} = ${lua(value[k])}`).join(", ")} }`;
    }

    Component {
        id: conversation

        Socket {
            id: socket

            property string command
            property var done

            connected: true
            onConnectedChanged: {
                if (connected) {
                    write(command);
                    flush();
                } else {
                    if (done)
                        done(answer.text);
                    destroy();
                }
            }

            parser: StdioCollector {
                id: answer
                waitForEnd: false
                // Hang up as soon as the answer is complete. If Hyprland does it first,
                // Quickshell writes a warning to the log every time.
                onTextChanged: {
                    if (!socket.command.startsWith("j/") || /[\]}]\s*$/.test(text) && root.parse(text))
                        socket.connected = false;
                }
            }
        }
    }
}
