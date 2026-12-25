import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "PRIVACY & SECURITY"

        OptionToggle {
            label: "Lock before suspend"
            desc: "Always lock the session before the system sleeps (fail closed)"
            checked: Config.security.lockBeforeSuspend
            onToggled: v => Config.security.lockBeforeSuspend = v
        }
        OptionSelect {
            visible: BluetoothSvc.paired.length > 0 || Config.lock.leash !== ""
            label: "Lock when this goes away"
            desc: "A phone or a watch that you always carry. A few seconds after its Bluetooth connection ends, the screen locks"
            entries: [{ name: "Nothing", value: "" }, ...BluetoothSvc.paired.map(d => ({ name: d.name || d.address, value: d.address }))]
            current: Config.lock.leash
            onSelected: v => Config.lock.leash = v
        }
    }

    SettingsGroup {
        title: "YOU"

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.large

            Face {
                id: face
                size: 64
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: Quickshell.env("USER")
                    font.weight: 600
                }
                StyledText {
                    Layout.fillWidth: true
                    text: face.visible ? "Your picture is on the lock screen" : "The lock screen can show a picture of you"
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
            IconButton {
                visible: face.visible
                icon: "delete"
                onClicked: painter.run(["mv", "-f", `${Paths.home}/.face`, `${Paths.home}/.face.old`])
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            TextButton {
                icon: "add_a_photo"
                text: "Choose a picture"
                onClicked: pictures.choose("Your picture", ["Pictures (*.png *.jpg *.jpeg *.webp *.avif)"], file => painter.run(["install", "-m", "644", "--", file, `${Paths.home}/.face`]))
            }
            TextButton {
                icon: "key"
                text: "Change your password"
                onClicked: Apps.terminal(["passwd"], true)
            }
            TextButton {
                visible: finger.reader
                icon: "fingerprint"
                text: "Teach it a finger"
                onClicked: Apps.terminal(["fprintd-enroll"], true)
            }
        }
        FilePicker {
            id: pictures
        }
        Process {
            id: painter
            function run(words): void {
                command = words;
                running = true;
            }
            onExited: Session.lookForFace()
        }
    }

    SettingsGroup {
        title: "FIREWALL"
        Component.onCompleted: Firewall.look()

        OptionToggle {
            enabled: Firewall.name !== "" && Firewall.name !== "rules" && !Firewall.busy
            label: "Keep others out"
            desc: Firewall.name === "" ? "Needs the package ufw or firewalld" : Firewall.name === "rules" ? "You have rules of your own for nftables or iptables"
                : `Nobody in the same network can connect to a program on this laptop, except for your phone, those who get files that you share, and guests of the hotspot. ${Firewall.name} does the work`
            checked: Firewall.on
            onToggled: v => Firewall.turn(v)
        }
        FirewallHint {
            Layout.fillWidth: true
            text: "Your phone, files that you share and guests of the hotspot can't get through yet."
        }
    }

    SettingsGroup {
        id: ssh
        title: "FROM OTHER COMPUTERS"
        Component.onCompleted: Network.inspect()        // for the address

        property string state: ""       // "missing", "on", "off", or "" until it is known
        property string port: "22"
        property bool keysOnly: false
        property int keys: 0            // how many may log in
        readonly property string place: `${Quickshell.env("USER")}@${(Network.details.address ?? "").split(/[\/,]/)[0] || "the address of this laptop"}`
        readonly property string extra: port === "22" ? "" : `-p ${port} `

        OptionToggle {
            enabled: (ssh.state === "on" || ssh.state === "off") && !sshWork.running
            label: "Log in with SSH"
            desc: ssh.state === "missing" ? "Needs the package openssh" : ssh.state !== "on" ? "To work on this laptop from another computer, or to fetch files from it"
                : `On the other computer: ssh ${ssh.extra}${ssh.place}`
            checked: ssh.state === "on"
            onToggled: v => {
                Auth.explain(v ? "Aether lets you log in to this laptop from other computers." : "Aether ends logging in to this laptop from other computers.");
                sshWork.exec([sshLook.script, v ? "on" : "off"]);
            }
        }
        OptionToggle {
            visible: ssh.state === "on"
            enabled: (ssh.keysOnly || ssh.keys > 0) && !sshWork.running
            label: "Only with a key"
            desc: ssh.keys > 0 ? `Nobody gets in who only knows or guesses your password. ${ssh.keys === 1 ? "One key" : `${ssh.keys} keys`} may log in`
                : `Safer than a password. First run this on the other computer: ssh-copy-id ${ssh.extra}${ssh.place}`
            checked: ssh.keysOnly
            onToggled: v => {
                Auth.explain(v ? "Aether lets others log in only with a key." : "Aether lets others log in with the password again.");
                sshWork.exec([sshLook.script, v ? "key" : "password"]);
            }
        }
        Process {
            id: sshLook
            readonly property string script: `${Paths.scripts}/ssh-login.sh`
            running: true
            command: [script, "status"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const [state, port, way, keys] = text.trim().split(" ");
                    ssh.state = state;
                    ssh.port = port ?? "22";
                    ssh.keysOnly = way === "key";
                    ssh.keys = parseInt(keys) || 0;
                }
            }
        }
        Process {
            id: sshWork
            onExited: {
                sshLook.running = true;
                doorsLook.running = true;
            }
        }
    }

    SettingsGroup {
        id: doors
        property var list: null         // { port, kind, who }, null until it is known
        title: "WHO LISTENS"

        // What the number of a port usually means, for programs of the system
        readonly property var usual: ({ 22: "SSH, to log in from another computer", 53: "Name server", 67: "Gives out addresses, for the hotspot", 68: "Gets an address from the router", 80: "Web server", 139: "Shared folders for Windows",
            443: "Web server", 445: "Shared folders for Windows", 546: "Gets an address from the router", 631: "Printing", 1716: "KDE Connect", 3389: "Remote desktop", 5353: "Finds devices in the network", 5355: "Finds names in the network",
            5900: "Remote desktop", 8384: "Syncthing", 11434: "Ollama", 22000: "Syncthing", 27036: "Steam" })

        Process {
            id: doorsLook
            running: true
            command: ["ss", "-Htulnp"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const found = {};
                    for (const line of text.split("\n")) {
                        const f = line.trim().split(/\s+/);
                        const at = f[4]?.lastIndexOf(":") ?? -1;
                        if (at < 0 || /^(127\.|\[::1\]|\[::ffff:127\.)/.test(f[4]))
                            continue;       // only this laptop itself gets there
                        const port = parseInt(f[4].slice(at + 1));
                        const who = line.match(/users:\(\("([^"]+)"/)?.[1] ?? "";
                        // Many programs ask something and wait for the answer on a high number
                        if (f[0] === "udp" && port >= 32768 && !who)
                            continue;
                        const key = `${port} ${who}`;
                        found[key] = { port, who: who || found[key]?.who || "", kind: found[key] && found[key].kind !== f[0] ? "tcp, udp" : f[0] };
                    }
                    doors.list = Object.keys(found).map(k => found[k]).sort((a, b) => a.port - b.port);
                }
            }
        }
        Note {
            text: doors.list === null ? "Looking…" : doors.list.length === 0 ? "No program waits for connections from others."
                : Firewall.on ? "These programs wait for connections. The firewall keeps others in the network away from most of them." : "Everybody in the same network can reach these programs. If you don't know one, look it up."
        }
        Repeater {
            model: doors.list ?? []

            RowLayout {
                id: door
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                StyledText {
                    Layout.preferredWidth: 60
                    horizontalAlignment: Text.AlignRight
                    text: door.modelData.port
                    font.family: Appearance.font.mono
                }
                StyledText {
                    Layout.preferredWidth: 60
                    text: door.modelData.kind
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    text: [door.modelData.who, doors.usual[door.modelData.port]].filter(t => t).join(": ") || "A service of the system"
                }
            }
        }
    }

    SettingsGroup {
        title: "LOCK SCREEN"

        OptionToggle {
            label: "Unlock with a finger"
            desc: finger.text
            enabled: finger.usable || Config.lock.fingerprint
            checked: Config.lock.fingerprint
            onToggled: v => Config.lock.fingerprint = v

            Process {
                id: finger
                property bool usable: false
                property bool reader: false     // there is one, with or without a finger that it knows
                property string text: "Next to your password"
                running: true
                command: ["sh", "-c", 'command -v fprintd-list >/dev/null || exit 3; timeout 6 fprintd-list "$(id -un)" 2>&1']
                stdout: StdioCollector { id: fingers }
                onExited: code => {
                    usable = / - #\d+: /.test(fingers.text);
                    reader = code !== 3 && !/No devices/i.test(fingers.text);
                    text = usable ? "Next to your password. For logging in and sudo, see the wiki of Arch about fprint"
                        : code === 3 ? "Needs the package fprintd, and a reader for fingerprints"
                        : /No devices/i.test(fingers.text) ? "This laptop has no reader that fprintd knows" : "Teach it a finger first, with the button above";
                }
            }
        }
        OptionToggle {
            label: "Clock"
            checked: Config.lock.showClock
            onToggled: v => Config.lock.showClock = v
        }
        OptionToggle {
            label: "Battery, network and notifications"
            desc: "Only how many notifications there are and from which apps, never what they say"
            checked: Config.lock.status
            onToggled: v => Config.lock.status = v
        }
        OptionToggle {
            label: "Music"
            desc: "What plays, with its buttons"
            checked: Config.lock.media
            onToggled: v => Config.lock.media = v
        }
        OptionToggle {
            label: "Buttons for sleep, restart and shut down"
            checked: Config.lock.power
            onToggled: v => Config.lock.power = v
        }
        OptionToggle {
            label: "Blur the wallpaper"
            checked: Config.lock.blurWallpaper
            onToggled: v => Config.lock.blurWallpaper = v
        }
    }

    SettingsGroup {
        id: login
        property string state: ""
        title: "LOGIN SCREEN"

        Process {
            running: true
            command: [`${Paths.scripts}/login-screen.sh`, "status"]
            stdout: StdioCollector {
                onStreamFinished: login.state = text.trim()
            }
        }
        Note {
            text: login.state.startsWith("installed") ? "You have the one that looks like Aether. It follows your colors, wallpaper, picture and keyboard layout."
                : "What you see before you log in can look like Aether, too. It needs the package greetd, and takes the place of SDDM, GDM or what you have. A terminal opens and asks before it changes anything."
        }
        Note {
            visible: login.state.includes("another version")
            text: "It comes from an older version of Aether. Set it up again to bring it up to date."
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            TextButton {
                icon: "login"
                text: login.state.startsWith("installed") ? "Set it up again" : "Set it up"
                onClicked: Apps.terminal([`${Paths.data}/bin/aether`, "login-screen", "install"], true)
            }
            TextButton {
                visible: login.state.startsWith("installed")
                kind: "plain"
                icon: "undo"
                text: "Back to the one before"
                onClicked: Apps.terminal([`${Paths.data}/bin/aether`, "login-screen", "remove"], true)
            }
        }
    }

    SettingsGroup {
        title: "WHAT AETHER GUARANTEES"

        component Guarantee: RowLayout {
            property alias text: t.text
            Layout.fillWidth: true
            spacing: Appearance.padding.normal

            MaterialIcon {
                Layout.alignment: Qt.AlignTop
                text: "verified_user"
                font.pixelSize: Appearance.font.large
                color: Theme.primary
            }
            StyledText {
                id: t
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        Guarantee { text: "Zero telemetry. Aether only asks the internet for what you switch on or ask for: weather, calendars from the web, updates, wallpapers, lyrics, exchange rates, the assistant, and some extensions. SECURITY.md lists each address. If your music player gives a web address for the album cover, the cover is loaded from there." }
        Guarantee { text: "API keys live in the system keyring (libsecret). They are never written to config files and never appear in process arguments." }
        Guarantee { text: "The lock screen uses the ext-session-lock protocol and PAM. If the shell crashes while locked, the compositor keeps the session locked. There is no IPC unlock path." }
        Guarantee { text: "Every screenshot and recording shows a notification. Nothing is captured silently." }
        Guarantee { text: "Clipboard entries marked sensitive by password managers are discarded before they ever reach the history database." }
        Guarantee { text: "Wi-Fi passwords and clipboard contents are passed to system tools via stdin, never via world-readable command lines." }
        Guarantee { text: "Config and state directories are created with 0700 permissions; captures and history files with 0600." }
    }
}
