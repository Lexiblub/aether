pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * AI assistant service. Local-first: Ollama needs no key and no cloud.
 * Providers with a key (Anthropic, and OpenAI or anything that speaks like it):
 *   - API keys live ONLY in the system keyring (scripts/ai-key.sh, libsecret)
 *   - the key reaches curl through a pipe, the question via stdin: no files, never argv
 * Nothing is sent anywhere until Config.ai.enabled is true and the user sends.
 */
Singleton {
    id: root

    // { role: "user"|"assistant", content, shown (shorter, if there is a long text in it), data (a picture, base64) }
    property var messages: []

    // What the next question is about, if you selected something first
    property string about: ""
    property string picture: ""         // a file, which goes away again

    property bool busy: false
    property string error: ""
    property bool keyPresent: false

    readonly property string provider: Config.ai.provider
    readonly property string address: (provider === "anthropic" ? "https://api.anthropic.com/v1"
                                    : provider === "openai" ? Config.ai.openaiUrl
                                    : Config.ai.ollamaUrl).replace(/\/+$/, "")
    readonly property string host: address.replace(/^\w+:\/\//, "").replace(/[\/?].*$/, "").replace(/^.*@/, "")
    readonly property bool isLocal: /^(localhost|127\.[\d.]+|\[::1\])(:\d+)?$/.test(host)      // on this laptop
    readonly property bool needsKey: /^api\.(anthropic|openai)\.com$/.test(host)
    readonly property string model: provider === "anthropic" ? Config.ai.anthropicModel
                                  : provider === "openai" ? Config.ai.openaiModel
                                  : Config.ai.ollamaModel
    property var models: []             // what there is to choose from, after lookForModels()

    onAddressChanged: {
        models = [];
        checkKey();
    }
    Component.onCompleted: checkKey()

    function setModel(name: string): void {
        Config.ai[`${provider}Model`] = name;
    }

    /** Asks the provider for the names of its models. Nothing of yours is sent. */
    function lookForModels(): void {
        if (!Config.ai.enabled)
            return;
        if (provider === "ollama")
            lister.command = ["curl", "-s", "--max-time", "4", `${address}/api/tags`];
        else
            lister.command = curl("", 10, `${address}/models`);
        lister.running = true;
    }

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const answer = JSON.parse(text);
                    root.models = (answer.models ?? answer.data ?? []).map(m => m.name ?? m.id).filter(m => m).sort();
                } catch (e) {
                    root.models = [];
                }
            }
        }
    }

    /** Asks about the text that is selected in a window. */
    function askSelection(): void {
        selection.running = true;
    }

    Process {
        id: selection
        command: ["timeout", "3", "wl-paste", "--primary", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim()) {
                    Indicator.say("text_select_start", "Select some text first");
                    return;
                }
                root.picture = "";
                root.about = text.slice(0, 60000).trim();
                Visibilities.open("assistant", "");
            }
        }
    }

    /** Lets you choose a part of the screen to ask about. */
    function askScreen(): void {
        Capture.choosePicture(1568, file => {
            about = "";
            picture = file;
            Visibilities.open("assistant", "");
        });
    }

    function send(text: string): void {
        if (busy || !text.trim() || !Config.ai.enabled)
            return;
        const question = { role: "user", content: text.trim() };
        if (about) {
            question.shown = `${question.content}\n\n> ${about.replace(/\s+/g, " ").slice(0, 160)}${about.length > 160 ? "…" : ""}`;
            question.content += `\n\n${about}`;
            about = "";
        }
        if (picture) {
            reader.question = question;
            reader.command = ["sh", "-c", 'base64 -w0 -- "$1"; rm -f -- "$1"', "sh", picture];
            reader.running = true;
            picture = "";
        } else {
            ask(question);
        }
    }

    Process {
        id: reader
        property var question
        stdout: StdioCollector {
            onStreamFinished: root.ask(Object.assign(reader.question, { data: text }))
        }
    }

    /** The way each of them wants a picture. */
    function forProvider(m): var {
        const { role, content, data } = m;
        if (!data)
            return { role, content };
        if (provider === "anthropic")
            return { role, content: [{ type: "image", source: { type: "base64", media_type: "image/png", data } }, { type: "text", text: content }] };
        if (provider === "openai")
            return { role, content: [{ type: "text", text: content }, { type: "image_url", image_url: { url: `data:image/png;base64,${data}` } }] };
        return { role, content, images: [data] };
    }

    function ask(question): void {
        error = "";
        const history = [...messages, question].map(forProvider);
        messages = [...messages, question, { role: "assistant", content: "" }];
        busy = true;

        const system = { role: "system", content: Config.ai.systemPrompt };
        const body = { model, stream: true };
        if (provider === "anthropic")
            Object.assign(body, { max_tokens: 8192, system: system.content, messages: history });
        else
            Object.assign(body, { messages: [system, ...history] });

        proc.payload = JSON.stringify(body);
        proc.command = provider === "ollama" ? ["curl", "-sN", "--max-time", "300", "-H", "content-type: application/json", "--data-binary", "@-", `${address}/api/chat`]
            : curl("-N --data-binary @-", 300, `${address}/${provider === "anthropic" ? "messages" : "chat/completions"}`);
        proc.noise = "";            // if the last one is still on its way out, this one starts after it
        proc.stdinEnabled = true;
        proc.running = true;
    }

    /** curl with the key from the keyring. A pipe hands it over, so it is neither in a file nor among the arguments. */
    function curl(options: string, seconds: int, url: string): var {
        const header = provider === "anthropic" ? "x-api-key: $key\nanthropic-version: 2023-06-01" : "Authorization: Bearer $key";
        return ["sh", "-c", `key="$("$1" get "$2" </dev/null)" || [ "$3" = false ] || { echo '__AETHER_ERR__ There is no API key in the keyring. Add one in Settings, AI.'; exit 9; }
[ "$key" ] || exec curl -s ${options} --max-time "$4" -H 'content-type: application/json' "$5"
exec curl -s ${options} --max-time "$4" -H @/dev/fd/3 -H 'content-type: application/json' "$5" 3<<KEY
${header}
KEY`, "sh", `${Paths.scripts}/ai-key.sh`, provider, `${needsKey}`, `${seconds}`, url];
    }

    function stop(): void {
        proc.stopped = proc.running;
        proc.running = false;
        finish();
        busy = false;
    }

    function clear(): void {
        stop();
        messages = [];
        error = "";
        about = "";
        picture = "";
    }

    // Words come faster than anyone can read, and each time the answer has to be laid out again
    property string waiting: ""

    function append(text: string): void {
        waiting += text;
        if (!flush.running)
            flush.start();
    }

    Timer {
        id: flush
        interval: 80
        onTriggered: root.finish()
    }

    function finish(): void {
        flush.stop();
        const last = messages[messages.length - 1];
        if (last?.role === "assistant" && waiting)
            messages = [...messages.slice(0, -1), { role: last.role, content: last.content + waiting }];
        waiting = "";
    }

    /** Some models write down what they think before they answer. */
    function forgetThoughts(): void {
        const last = messages[messages.length - 1];
        if (last?.role === "assistant" && last.content.startsWith("<think>"))
            messages = [...messages.slice(0, -1), { role: last.role, content: last.content.replace(/^<think>[^]*?(<\/think>\s*|$)/, "") }];
    }

    Process {
        id: proc
        property string payload: ""
        property string noise: ""
        property bool stopped: false

        onStarted: {
            write(payload);
            stdinEnabled = false;
            payload = "";
        }
        stdout: SplitParser {
            onRead: line => {
                line = line.trim();
                if (!line || proc.stopped)
                    return;
                if (line.startsWith("__AETHER_ERR__")) {
                    root.error = line.slice(15);
                    return;
                }
                try {
                    if (root.provider === "ollama") {
                        const obj = JSON.parse(line);
                        if (obj.message?.content)
                            root.append(obj.message.content);
                        if (obj.error)
                            root.error = obj.error;
                        return;
                    }
                    if (!line.startsWith("data:")) {
                        if (!/^(event|id|retry)?:/.test(line))
                            proc.noise += line;       // if something is wrong, the answer is not a stream
                        return;
                    }
                    const data = line.slice(5).trim();
                    if (data === "[DONE]")
                        return;
                    const obj = JSON.parse(data);
                    if (obj.error)
                        root.error = obj.error.message ?? "The provider reports an error.";
                    else if (obj.type === "content_block_delta" && obj.delta?.type === "text_delta")
                        root.append(obj.delta.text);
                    else if (obj.choices?.[0]?.delta?.content)
                        root.append(obj.choices[0].delta.content);
                } catch (e) {
                    // Non-JSON noise (SSE event: lines, pings) — ignore
                }
            }
        }

        onExited: (code, status) => {
            if (stopped) {          // by you. Perhaps the next question is on its way already
                stopped = false;
                return;
            }
            root.finish();
            root.busy = false;
            root.forgetThoughts();
            if (!root.error) {
                try {
                    root.error = JSON.parse(noise).error.message;
                } catch (e) {
                    // it was no message
                }
            }
            if (code !== 0 && !root.error)
                root.error = root.provider === "ollama" ? "Could not reach Ollama. Is it running? (systemctl --user start ollama)"
                    : `Could not reach ${root.host}.`;
            // Drop the empty assistant bubble on failure
            const last = root.messages[root.messages.length - 1];
            if (last && last.role === "assistant" && last.content === "")
                root.messages = root.messages.slice(0, -1);
        }
    }

    // --- keyring management (used by settings UI) ---

    function checkKey(): void {
        if (provider === "ollama") {
            keyPresent = true;
            return;
        }
        keyCheck.command = [`${Paths.scripts}/ai-key.sh`, "has", provider];
        keyCheck.running = true;
    }

    /** Key travels via stdin to secret-tool; never argv, never disk. */
    function storeKey(key: string): void {
        keyStore.command = [`${Paths.scripts}/ai-key.sh`, "set", provider];
        keyStore.running = true;
        keyStore.write(key);
        keyStore.stdinEnabled = false;
    }

    function deleteKey(): void {
        Quickshell.execDetached([`${Paths.scripts}/ai-key.sh`, "del", provider]);
        keyPresent = false;
    }

    Process {
        id: keyCheck
        onExited: code => root.keyPresent = (code === 0)
    }

    Process {
        id: keyStore
        stdinEnabled: true
        onExited: {
            keyStore.stdinEnabled = true;
            root.checkKey();
        }
    }
}
