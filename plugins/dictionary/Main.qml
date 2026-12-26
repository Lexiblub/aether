import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Asks Wiktionary when you stop typing for a moment. The launcher and the panel use the same question. */
Scope {
    id: root

    property string word: ""            // in the panel
    property string wanted: ""
    property string answered: ""        // the one that the answer is for
    property var answer: []             // [{ language, kind, meanings: [{ text, example }] }]
    property string problem: ""
    readonly property bool busy: wanted !== answered

    function ask(question: string): void {
        if (question === wanted)
            return;
        wanted = question;
        pause.restart();
    }

    // The page has text with tags. Only the text counts
    function plain(html: string): string {
        const names = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " ", ndash: "–", mdash: "—", hellip: "…", rsquo: "’", lsquo: "‘", ldquo: "“", rdquo: "”" };
        return html.replace(/<style[\s\S]*?<\/style>/gi, "").replace(/<[^>]*>/g, "").replace(/&(#x?[0-9a-f]+|\w+);/gi, (all, name) => {
            if (name[0] !== "#")
                return names[name] ?? all;
            const code = parseInt(name[1].toLowerCase() === "x" ? `0x${name.slice(2)}` : name.slice(1));
            return code > 0 && code < 0x110000 ? String.fromCodePoint(code) : all;
        }).replace(/\s+/g, " ").trim();
    }

    Timer {
        id: pause
        interval: 500
        onTriggered: {
            asker.running = false;
            asker.question = root.wanted;
            asker.again = false;
            asker.running = true;
        }
    }
    Process {
        id: asker
        property string question
        property bool again: false      // the same word with the other kind of first letter
        readonly property string spelled: again ? (question[0] === question[0].toLowerCase() ? question[0].toUpperCase() : question[0].toLowerCase()) + question.slice(1) : question
        command: ["curl", "-sS", "--max-time", "10", "--user-agent", "Aether desktop shell", "-w", "\n%{http_code}", `https://en.wiktionary.org/api/rest_v1/page/definition/${encodeURIComponent(spelled.replace(/ /g, "_"))}?redirect=true`]
        stdout: StdioCollector {
            id: said
        }
        onExited: code => {
            if (question !== root.wanted)
                return;
            const at = said.text.lastIndexOf("\n"), status = said.text.slice(at + 1).trim();
            if (code === 0 && status === "404" && !again) {
                again = true;
                running = true;
                return;
            }
            let found = [];
            root.problem = code === 127 ? "curl is not installed" : code !== 0 ? "Wiktionary does not answer" : status === "404" ? "Wiktionary does not know this word" : "";
            if (!root.problem) {
                try {
                    const all = JSON.parse(said.text.slice(0, at));
                    for (const code of Object.keys(all))
                        for (const part of all[code])
                            found.push({ language: root.plain(part.language ?? ""), kind: root.plain(part.partOfSpeech ?? ""), meanings: part.definitions.map(d => ({ text: root.plain(d.definition ?? ""), example: root.plain(d.parsedExamples?.[0]?.example ?? d.examples?.[0] ?? "") })).filter(m => m.text) });
                } catch (e) {
                    root.problem = "The answer makes no sense";
                }
            }
            // English first, then as the page has them
            found = found.filter(p => p.meanings.length);
            root.answer = [...found.filter(p => p.language === "English"), ...found.filter(p => p.language !== "English")];
            if (!root.problem && !root.answer.length)
                root.problem = "Wiktionary does not explain this word";
            root.answered = question;
        }
    }

    function results(text: string): var {
        const said = text.match(/^(?:define|def|meaning of|what does)\s+(\S.*?)(?:\s+mean\??)?$/i);
        if (!said)
            return [];
        const word = said[1].trim();
        if (word !== wanted)
            Qt.callLater(() => ask(word));
        if (word !== answered)
            return [{ name: "…", desc: `What does ${word} mean?`, symbol: "dictionary", score: 3000, stay: true, run: () => {} }];
        if (problem)
            return [{ name: problem, desc: word, symbol: "dictionary", score: 3000, stay: true, run: () => {} }];
        const rows = answer.reduce((all, part) => [...all, ...part.meanings.slice(0, 3).map(m => ({ name: m.text, desc: `${part.language}, ${part.kind.toLowerCase()}`, symbol: "dictionary", run: () => Apps.copy(m.text) }))], []).slice(0, 7);
        return [...rows, { name: `Everything about ${word}`, desc: "With examples", symbol: "menu_book", run: () => show(word) }].map((r, i) => Object.assign(r, { score: 3000 - i }));
    }

    function show(text: string): void {
        // Of a whole sentence only the first word would make sense, so it stays as it is
        word = text.replace(/\s+/g, " ").trim().slice(0, 80);
        Visibilities.open("dictionary", "");
    }
    readonly property string question: Visibilities.current === "dictionary" ? word.trim() : ""
    onQuestionChanged: if (question)
        ask(question)

    readonly property var actions: [
        { id: "define", name: "What does this word mean?", desc: "The one that you selected, or one that you type", symbol: "dictionary", words: "dictionary wiktionary definition look up", run: arg => arg ? show(arg) : selection.running = true }
    ]
    Process {
        id: selection
        command: ["timeout", "3", "wl-paste", "--primary", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: root.show(text)
        }
    }

    LazyLoader {
        active: Visibilities.current === "dictionary"
        DictionaryPanel {
            main: root
        }
    }
}
