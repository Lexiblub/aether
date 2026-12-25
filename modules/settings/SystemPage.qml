import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    property var facts: []        // { name, value }
    property list<string> problems: []

    Process {
        running: true
        command: [`${Paths.scripts}/system-info.sh`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l).map(l => l.split("\t"));
                page.facts = lines.filter(l => l[0] !== "problem").map(l => ({ name: l[0], value: l[1] }));
                page.problems = lines.filter(l => l[0] === "problem").map(l => l[1]);
            }
        }
    }

    SettingsGroup {
        title: "THIS LAPTOP"

        Repeater {
            model: page.facts

            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                StyledText {
                    Layout.preferredWidth: 120
                    Layout.alignment: Qt.AlignTop
                    text: modelData.name
                    color: Theme.overSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    text: modelData.value
                    wrapMode: Text.Wrap
                }
            }
        }
        Repeater {
            model: page.problems

            RowLayout {
                required property string modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: "error"
                    color: Theme.error
                }
                StyledText {
                    Layout.fillWidth: true
                    text: modelData
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            TextButton {
                icon: "content_copy"
                text: "Copy"
                onClicked: {
                    Quickshell.clipboardText = page.facts.map(f => `${f.name}: ${f.value}`).join("\n");
                    Indicator.say("content_copy", "Copied");
                }
            }
            TextButton {
                icon: "monitoring"
                text: "Task manager"
                onClicked: Visibilities.open("tasks", "")
            }
            TextButton {
                icon: "cleaning_services"
                text: "Free up space"
                onClicked: Actions.run("cleanUp", "")
            }
            TextButton {
                icon: "health_and_safety"
                text: "Check Aether"
                onClicked: Apps.terminal([`${Paths.data}/bin/aether`, "doctor"], true)
            }
        }
    }

    SettingsGroup {
        id: extras
        title: "MORE THAT AETHER CAN DO"
        Component.onCompleted: Extras.look()

        property bool unfolded: false

        Note {
            text: Extras.list.length && !Extras.missing.length ? "Everything is installed." : "Each of these needs another small program. A terminal opens and installs it."
        }
        Repeater {
            model: extras.unfolded || Extras.missing.length < 7 ? Extras.missing : Extras.missing.slice(0, 5)

            RowLayout {
                id: extra
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: extra.modelData.symbol
                    color: Theme.primary
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: extra.modelData.name
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: [extra.modelData.text, `${extra.modelData.state === "aur" ? "Only in the AUR: " : ""}${extra.modelData.packages}`].filter(t => t).join("  ·  ")
                        wrapMode: Text.Wrap
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }
                TextButton {
                    text: extra.modelData.state === "aur" ? "Look at it" : "Install"
                    onClicked: extra.modelData.state === "aur" ? Apps.openWith(`https://aur.archlinux.org/packages/${extra.modelData.packages}`) : Extras.install(extra.modelData.name)
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            TextButton {
                visible: !extras.unfolded && Extras.missing.length >= 7
                icon: "expand_more"
                text: `${Extras.missing.length - 5} more`
                onClicked: extras.unfolded = true
            }
            TextButton {
                visible: Extras.missing.filter(e => e.state === "missing").length > 1
                icon: "download"
                text: "Install all of them"
                onClicked: Extras.install("all")
            }
        }
    }

    SettingsGroup {
        title: "UPDATES"

        OptionToggle {
            label: "Look for updates"
            desc: "Asks the package servers in the background, and shows a button in the bar if there are some"
            checked: Config.updates.check
            onToggled: v => Config.updates.check = v
        }
        OptionSlider {
            enabled: Config.updates.check
            label: "How often to look"
            value: Config.updates.every
            from: 1; to: 48; stepSize: 1
            fmt: v => v < 2 ? "every hour" : `every ${Math.round(v)} hours`
            onMoved: v => Config.updates.every = Math.round(v)
        }
        OptionToggle {
            enabled: Config.updates.check
            label: "Arch news"
            desc: "Shows what archlinux.org wants you to read before an update"
            checked: Config.updates.news
            onToggled: v => Config.updates.news = v
        }
        OptionSlider {
            enabled: Config.updates.check
            label: "Tell me about them"
            value: Config.updates.tell
            from: 0; to: 100; stepSize: 5
            fmt: v => v > 0 ? `from ${Math.round(v)} updates on` : "never"
            onMoved: v => Config.updates.tell = Math.round(v)
        }
        OptionToggle {
            label: "Snapshot before an update"
            desc: "If you use snapper or Timeshift. Then the whole system can go back to how it was"
            checked: Config.updates.snapshot
            onToggled: v => Config.updates.snapshot = v
        }
        RowLayout {
            TextButton {
                icon: "deployed_code_update"
                text: "Update now"
                onClicked: Updates.install()
            }
            TextButton {
                kind: "plain"
                icon: "undo"
                text: "Go back to before the last update"
                onClicked: Updates.undo()
            }
        }
        Note {
            text: "Needs checkupdates from pacman-contrib. With paru or yay it finds AUR updates too, with Flatpak those apps, and with fwupd new firmware for the mainboard, disks and docks."
        }
    }

    SettingsGroup {
        title: "USB DRIVES AND THE DISK"

        OptionToggle {
            label: "Watch for USB sticks, cards and disks"
            desc: "Shows them in the bar and in the control center. Needs udisks2"
            checked: Config.drives.watch
            onToggled: v => Config.drives.watch = v
        }
        OptionToggle {
            enabled: Config.drives.watch
            label: "Tell me about new ones"
            checked: Config.drives.tell
            onToggled: v => Config.drives.tell = v
        }
        OptionToggle {
            enabled: Config.drives.watch
            label: "Open new ones for reading at once"
            desc: "Otherwise when you click on Open"
            checked: Config.drives.automount
            onToggled: v => Config.drives.automount = v
        }
        OptionSlider {
            label: "Warn when the disk is almost full"
            value: Config.drives.lowSpace
            from: 0; to: 50; stepSize: 1
            fmt: v => v > 0 ? `at ${Math.round(v)} GiB` : "never"
            onMoved: v => Config.drives.lowSpace = Math.round(v)
        }
        OptionToggle {
            label: "Warn when a disk may fail soon"
            desc: "Disks notice that themselves. Aether asks them once a day"
            checked: Config.drives.health
            onToggled: v => Config.drives.health = v
        }
    }

    SettingsGroup {
        id: paper
        property bool ready: false              // CUPS is installed
        property var printers: []         // { name, usual, jobs }
        title: "PRINTERS"

        Process {
            id: printerLooker
            running: true
            command: ["sh", "-c", `command -v lpstat >/dev/null || exit 3
                usual=$(lpstat -d 2>/dev/null | sed -n 's/^.*: //p')
                lpstat -e 2>/dev/null | while read -r p; do printf '%s\\t%s\\t%s\\n' "$p" "$([ "$p" = "$usual" ] && echo yes)" "$(lpstat -o "$p" 2>/dev/null | wc -l)"; done`]
            stdout: StdioCollector {
                onStreamFinished: paper.printers = text.split("\n").filter(l => l).map(l => l.split("\t")).map(f => ({ name: f[0], usual: f[1] === "yes", jobs: +f[2] }))
            }
            onExited: code => paper.ready = code !== 3
        }
        Process {
            id: printerSetter
            onExited: printerLooker.running = true
        }
        Repeater {
            model: paper.printers

            RowLayout {
                id: printer
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: "print"
                    color: printer.modelData.usual ? Theme.primary : Theme.overSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    text: printer.modelData.name.replace(/_/g, " ") + (printer.modelData.jobs ? `  ·  ${printer.modelData.jobs} waiting` : "")
                }
                TextButton {
                    visible: printer.modelData.jobs > 0
                    kind: "danger"
                    text: "Cancel all"
                    onClicked: {
                        printerSetter.command = ["cancel", "-a", printer.modelData.name];
                        printerSetter.running = true;
                    }
                }
                TextButton {
                    kind: printer.modelData.usual ? "tonal" : "plain"
                    text: printer.modelData.usual ? "The usual one" : "Use this one"
                    onClicked: {
                        printerSetter.command = ["lpoptions", "-d", printer.modelData.name];
                        printerSetter.running = true;
                    }
                }
            }
        }
        TextButton {
            visible: paper.ready
            icon: "add"
            text: "Add a printer, and more settings"
            onClicked: Quickshell.execDetached(["sh", "-c", "command -v system-config-printer >/dev/null && exec system-config-printer; exec xdg-open http://localhost:631/admin"])
        }
        Note {
            text: !paper.ready ? "Needs the package cups, and its service: systemctl enable --now cups.socket" : paper.printers.length ? "Most printers in the same network appear by themselves." : "There is none yet. Most printers in the same network appear by themselves, if avahi and nss-mdns are installed."
        }
    }

    SettingsGroup {
        title: "PASSWORDS"

        OptionToggle {
            label: "Ask for the password in Aether"
            desc: "When a program needs more rights, such as to change the system. If another program does that already, it stays in charge"
            checked: Config.security.passwordDialog
            onToggled: v => Config.security.passwordDialog = v
        }
    }

    SettingsGroup {
        id: backup
        title: "ALL SETTINGS IN A FILE"

        property string saved: ""       // the file that was just written
        property string file: ""        // one that you chose
        property var inside: []         // what is in it
        property string problem: ""
        property bool sure: false

        Process {
            id: saver
            command: [`${Paths.scripts}/backup.sh`, "save"]
            stdout: StdioCollector {
                onStreamFinished: backup.saved = text.trim()
            }
            stderr: StdioCollector {
                onStreamFinished: backup.problem = text.trim()
            }
        }
        Process {
            id: looker
            command: [`${Paths.scripts}/backup.sh`, "show", backup.file]
            stdout: StdioCollector {
                onStreamFinished: backup.inside = text.split("\n").filter(l => l)
            }
            stderr: StdioCollector {
                onStreamFinished: backup.problem = text.trim()
            }
        }
        FilePicker {
            id: picker
        }

        Note {
            text: "To keep them, or to take them to another laptop. Passwords and keys are not in it, and neither are your notes and the to-do list. The settings from before are always kept."
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            TextButton {
                icon: "save"
                text: "Save them"
                onClicked: {
                    backup.problem = "";
                    saver.running = true;
                }
            }
            TextButton {
                icon: "upload_file"
                text: "Load them…"
                onClicked: picker.choose("Settings from a file", ["Settings (*.tar.gz)"], file => {
                    backup.problem = "";
                    backup.inside = [];
                    backup.file = file;
                    looker.running = true;
                })
            }
            TextButton {
                kind: backup.sure ? "danger" : "tonal"
                icon: "restart_alt"
                text: backup.sure ? "Yes, start over" : "Start over"
                onClicked: {
                    if (backup.sure)
                        Quickshell.execDetached([`${Paths.data}/bin/aether`, "reset", "--yes"]);
                    backup.sure = !backup.sure;
                }
            }
        }
        RowLayout {
            visible: backup.saved !== ""
            StyledText {
                Layout.fillWidth: true
                text: `Saved as ${Paths.shortenHome(backup.saved)}`
            }
            TextButton {
                kind: "plain"
                text: "Show it"
                onClicked: Capture.showInFolder(backup.saved)
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: backup.problem !== ""
            text: backup.problem
            wrapMode: Text.Wrap
            color: Theme.error
        }
        StyledText {
            Layout.fillWidth: true
            visible: backup.inside.length > 0
            text: `${backup.file.split("/").pop()}\n${backup.inside.slice(0, 14).join("\n")}${backup.inside.length > 14 ? `\nand ${backup.inside.length - 14} more` : ""}`
            wrapMode: Text.Wrap
            maximumLineCount: 30
            font.pixelSize: Appearance.font.small
        }
        RowLayout {
            visible: backup.inside.length > 0
            StyledText {
                Layout.fillWidth: true
                text: "Commands and programs in it will run. Only use a file that you saved yourself, or that you trust."
                wrapMode: Text.Wrap
                color: Theme.tertiary
            }
            TextButton {
                kind: "filled"
                text: "Use them"
                onClicked: Quickshell.execDetached([`${Paths.data}/bin/aether`, "restore", "--yes", backup.file])
            }
        }
    }
}
