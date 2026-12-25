import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.services

/**
 * A button of your own, from Config.bar.buttons. 'text' is a command whose output the
 * button shows: plain text, or the JSON that Waybar's modules use.
 */
BarButton {
    id: root

    readonly property var button: Config.bar.buttons.find(b => `own:${b.name}` === name) ?? {}
    property var said: ({})

    icon: said.icon ?? button.icon ?? (button.text ? "" : "smart_button")
    text: said.text ?? ""
    hint: said.tooltip || button.name || ""
    color: /critical|urgent|error/.test(said.class ?? "") ? Theme.error : /warning/.test(said.class ?? "") ? Theme.tertiary : Theme.overSurfaceVariant
    shown: !button.text || text !== "" || !!said.icon

    function start(command: string): void {
        if (command)
            Quickshell.execDetached(["sh", "-c", command]);
        if (button.text)
            soon.restart();
    }

    onClicked: start(button.command)
    onRightClicked: start(button.right)
    onMiddleClicked: start(button.middle)

    Timer {
        id: soon
        interval: 300
        onTriggered: reader.running = true
    }

    Timer {
        // 0 = only once, and after a click
        interval: Math.max(1, root.button.every || 0) * 1000
        running: !!root.button.text && root.button.every > 0 && !Visibilities.locked
        repeat: true
        onTriggered: reader.running = true
    }

    Process {
        id: reader
        running: !!root.button.text
        command: ["sh", "-c", root.button.text ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const answer = text.trim();
                let said = { text: answer.split("\n")[0] };
                if (answer.startsWith("{")) {
                    try {
                        said = JSON.parse(answer);
                    } catch (e) {}
                }
                root.said = said;
            }
        }
    }
}
