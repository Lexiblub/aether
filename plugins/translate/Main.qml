import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Asks when you stop typing for a moment. The launcher and the panel use the same question. */
Scope {
    id: root

    readonly property string own: Plugins.option("translate", "to", "") || (/^[a-z]{2}_/.test(Qt.locale().name) ? Qt.locale().name.slice(0, 2) : "en")
    property string to: ""              // for the panel, "" = your own language
    property string what: ""            // the text there

    property string wanted: ""          // "language text"
    property string answered: ""        // the one that the answer is for
    property string answer: ""
    readonly property bool busy: wanted !== answered

    function ask(question: string): void {
        if (question === wanted)
            return;
        wanted = question;
        pause.restart();
    }

    function results(text: string): var {
        const words = text.match(/^tl\s+(?:([a-z]{2,3}(?:-[A-Z]{2})?)\s+)?(\S.*)$/);
        if (!words)
            return [];
        const to = words[1] || own, question = `${to} ${words[2]}`;
        if (question !== wanted)
            Qt.callLater(() => ask(question));
        const known = question === answered;
        return [{ name: known ? answer || "No translation" : "…", desc: known ? `In ${to}  ·  Enter copies it` : `Into ${to}`, symbol: "translate", big: true, alone: true, stay: !known || !answer, run: () => {
            if (known && answer)
                Apps.copy(answer);
        } }];
    }

    // ----- the panel -----

    function show(text: string): void {
        what = text;
        Visibilities.open("translate", "");
    }

    readonly property string question: Visibilities.current === "translate" && what.trim() ? `${to || own} ${what.trim()}` : ""
    onQuestionChanged: {
        if (question)
            ask(question);
    }

    readonly property list<var> actions: [
        { id: "translate", name: "Translate", desc: "What you selected, or what you type", symbol: "translate", words: "language google dictionary", run: () => selection.running = true },
        { id: "translateScreen", name: "Translate text on the screen", desc: "Also from pictures and videos", symbol: "translate", words: "ocr language", run: () => Capture.readText(text => show(text.replace(/([^\n])\n(?=[^\n])/g, "$1 "))) }
    ]

    Process {
        id: selection
        command: ["timeout", "1", "wl-paste", "--primary", "--no-newline", "--type", "text/plain"]
        stdout: StdioCollector {
            onStreamFinished: root.show(text.slice(0, 5000))
        }
    }

    LazyLoader {
        active: Visibilities.current === "translate"
        TranslatePanel {
            main: root
        }
    }

    // ----- the question -----

    Timer {
        id: pause
        interval: 500
        onTriggered: {
            asker.running = false;
            asker.question = root.wanted;
            asker.running = true;
        }
    }

    Process {
        id: asker
        property string question: ""
        // The text goes in from the side: everyone on this laptop can read the words of a command
        stdinEnabled: true
        command: ["timeout", "15", "trans", "-brief", "-no-ansi", `:${question.slice(0, question.indexOf(" "))}`]
        onStarted: {
            write(question.slice(question.indexOf(" ") + 1));
            stdinEnabled = false;
        }
        onExited: stdinEnabled = true
        stdout: StdioCollector {
            onStreamFinished: {
                root.answer = text.trim();
                root.answered = asker.question;
            }
        }
    }
}
