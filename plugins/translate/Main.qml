import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Asks when you stop typing for a moment. */
Scope {
    id: root

    readonly property string own: Plugins.option("translate", "to", "") || Qt.locale().name.slice(0, 2)
    property string wanted: ""          // "language text", as typed
    property string answered: ""        // the one that the answer is for
    property string answer: ""

    function results(text: string): var {
        const words = text.match(/^tl\s+(?:([a-z]{2,3}(?:-[A-Z]{2})?)\s+)?(\S.*)$/);
        if (!words)
            return [];
        const to = words[1] || own, what = words[2], question = `${to} ${what}`;
        if (question !== wanted)
            Qt.callLater(() => {
                wanted = question;
                pause.restart();
            });
        const known = question === answered;
        return [{ name: known ? answer || "No translation" : "…", desc: known ? `In ${to}  ·  Enter copies it` : `Into ${to}`, symbol: "translate", big: true, stay: !known || !answer, run: () => {
            if (known && answer)
                Apps.copy(answer);
        } }];
    }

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
        command: ["timeout", "15", "sh", "-c", 'printf "%s" "$2" | trans -brief -no-ansi ":$1"', "sh", question.slice(0, question.indexOf(" ")), question.slice(question.indexOf(" ") + 1)]
        stdout: StdioCollector {
            onStreamFinished: {
                root.answer = text.trim();
                root.answered = asker.question;
            }
        }
    }
}
