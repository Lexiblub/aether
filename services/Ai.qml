pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * AI assistant service. Local-first: Ollama needs no key and no cloud.
 * Cloud providers (Anthropic, OpenAI):
 *   - API keys live ONLY in the system keyring (scripts/ai-key.sh, libsecret)
 *   - the key reaches curl via a 0600 header file in XDG_RUNTIME_DIR, never argv
 *   - the request payload reaches curl via env + stdin, never argv
 * Nothing is sent anywhere until Config.ai.enabled is true and the user sends.
 */
Singleton {
    id: root

    property list<var> messages: []   // { role: "user"|"assistant", content }
    property bool busy: false
    property string error: ""
    property bool keyPresent: false

    readonly property string provider: Config.ai.provider
    readonly property bool isLocal: provider === "ollama"
    readonly property string model: provider === "anthropic" ? Config.ai.anthropicModel
                                  : provider === "openai" ? Config.ai.openaiModel
                                  : Config.ai.ollamaModel

    onProviderChanged: checkKey()
    Component.onCompleted: checkKey()

    function send(text: string): void {
        if (busy || !text.trim() || !Config.ai.enabled)
            return;
        error = "";
        messages = [...messages, { role: "user", content: text.trim() },
                                 { role: "assistant", content: "" }];
        busy = true;

        const history = messages.slice(0, -1).map(m => ({ role: m.role, content: m.content }));
        let payload, script;

        if (provider === "anthropic") {
            payload = JSON.stringify({
                model: Config.ai.anthropicModel,
                max_tokens: 8192,
                stream: true,
                system: Config.ai.systemPrompt,
                messages: history
            });
            script = keyedCurl("anthropic",
                `-H 'anthropic-version: 2023-06-01' https://api.anthropic.com/v1/messages`,
                "x-api-key: %s");
        } else if (provider === "openai") {
            payload = JSON.stringify({
                model: Config.ai.openaiModel,
                stream: true,
                messages: [{ role: "system", content: Config.ai.systemPrompt }, ...history]
            });
            script = keyedCurl("openai",
                "https://api.openai.com/v1/chat/completions",
                "Authorization: Bearer %s");
        } else {
            payload = JSON.stringify({
                model: Config.ai.ollamaModel,
                stream: true,
                messages: [{ role: "system", content: Config.ai.systemPrompt }, ...history]
            });
            script = `printf '%s' "$AETHER_AI_PAYLOAD" | curl -sN --max-time 300 ` +
                `-H 'content-type: application/json' --data-binary @- ` +
                `"$AETHER_AI_URL/api/chat"`;
        }

        proc.environment = ({ AETHER_AI_PAYLOAD: payload, AETHER_AI_URL: Config.ai.ollamaUrl });
        proc.command = ["sh", "-c", script];
        proc.running = true;
    }

    /** curl with the API key loaded from the keyring into a 0600 header file. */
    function keyedCurl(prov: string, urlPart: string, headerFmt: string): string {
        return `set -e; umask 077
hf="\${XDG_RUNTIME_DIR:-/tmp}/aether-ai-hdr.$$"
trap 'rm -f "$hf"' EXIT
key="$(${Paths.scripts}/ai-key.sh get ${prov})" || { echo '__AETHER_ERR__ No API key in keyring. Add one in Settings > AI.'; exit 9; }
printf '${headerFmt}\\n' "$key" > "$hf"
printf '%s' "$AETHER_AI_PAYLOAD" | curl -sN --max-time 180 -H @"$hf" -H 'content-type: application/json' --data-binary @- ${urlPart}`;
    }

    function stop(): void {
        proc.running = false;
        busy = false;
    }

    function clear(): void {
        messages = [];
        error = "";
    }

    function append(text: string): void {
        if (messages.length === 0)
            return;
        const last = messages[messages.length - 1];
        messages = [...messages.slice(0, -1), { role: last.role, content: last.content + text }];
    }

    Process {
        id: proc

        stdout: SplitParser {
            onRead: line => {
                line = line.trim();
                if (!line)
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
                    if (!line.startsWith("data:"))
                        return;
                    const data = line.slice(5).trim();
                    if (data === "[DONE]")
                        return;
                    const obj = JSON.parse(data);
                    if (root.provider === "anthropic") {
                        if (obj.type === "content_block_delta" && obj.delta?.type === "text_delta")
                            root.append(obj.delta.text);
                        else if (obj.type === "error")
                            root.error = obj.error?.message ?? "API error";
                    } else if (obj.choices?.[0]?.delta?.content) {
                        root.append(obj.choices[0].delta.content);
                    }
                } catch (e) {
                    // Non-JSON noise (SSE event: lines, pings) — ignore
                }
            }
        }

        onExited: (code, status) => {
            root.busy = false;
            if (code !== 0 && !root.error)
                root.error = root.isLocal
                    ? "Could not reach Ollama. Is it running? (systemctl --user start ollama)"
                    : "Request failed. Check your network and API key.";
            // Drop the empty assistant bubble on failure
            const last = root.messages[root.messages.length - 1];
            if (last && last.role === "assistant" && last.content === "")
                root.messages = root.messages.slice(0, -1);
        }
    }

    // --- keyring management (used by settings UI) ---

    function checkKey(): void {
        if (isLocal) {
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
