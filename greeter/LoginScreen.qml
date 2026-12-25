import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/**
 * Asks for the password and starts the session. greetd checks the password, this only
 * passes it on. Runs as the user 'greeter', who may not do anything else on this laptop.
 *
 * What it looks like comes from the folder that AETHER_LOOK names: colors, wallpaper and
 * picture of the one who installed it. Nothing from there is ever run.
 */
Scope {
    id: root

    readonly property string look: Quickshell.env("AETHER_LOOK") || "/var/lib/aether-greeter/look"
    readonly property string memory: Quickshell.env("AETHER_MEMORY") || "/var/lib/aether-greeter/memory"

    property list<var> users: []            // { id, name }
    property list<var> sessions: []         // { file, name, command, desktops }
    property string user: ""
    property string session: ""
    readonly property var userNow: users.find(u => u.id === user) ?? null
    readonly property var sessionNow: sessions.find(s => s.file === session) ?? null

    property bool busy: false               // the password is being checked
    property bool asked: false              // greetd waits for an answer
    property bool other: false              // for something else than the password, such as a code from your phone
    property bool readable: false           // and what you type may be seen
    property string waiting: ""             // what you typed before it asked
    property string said: ""                // such as "Place your finger on the reader"
    property bool failed: false
    signal wrong()

    // ----- who, and what to start -----

    Process {
        running: true
        command: ["sh", "-c", `
            min=$(sed -n 's/^UID_MIN[[:space:]]*//p' /etc/login.defs 2>/dev/null)
            getent passwd | awk -F: -v min="\${min:-1000}" '$3 >= min && $3 < 60000 && $7 !~ /(nologin|false)$/ { split($5, n, ","); print "user\\t" $1 "\\t" (n[1] ? n[1] : $1) }'
            for f in \${AETHER_SESSIONS:-/usr/share/wayland-sessions/*.desktop /usr/local/share/wayland-sessions/*.desktop}; do
                [ -f "$f" ] || continue
                get() { sed -n "s/^$1=//p" "$f" | head -1; }
                try=$(get TryExec)
                [ -z "$try" ] || command -v "$try" >/dev/null || continue
                [ "$(get Hidden)$(get NoDisplay)" = "" ] || continue
                printf 'session\\t%s\\t%s\\t%s\\t%s\\n' "$(basename "$f" .desktop)" "$(get Name)" "$(get Exec)" "$(get DesktopNames)"
            done
            cat "$1" 2>/dev/null`, "sh", `${root.memory}/last`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").map(l => l.split("\t"));
                const last = lines.find(l => l[0] === "last") ?? [];
                root.users = lines.filter(l => l[0] === "user").map(l => ({ id: l[1], name: l[2] }));
                root.sessions = lines.filter(l => l[0] === "session" && l[3]).map(l => ({ file: l[1], name: l[2], command: l[3], desktops: l[4] ?? "" }));
                root.session = (root.sessions.find(s => s.file === last[2]) ?? root.sessions.find(s => /hyprland/i.test(s.name)) ?? root.sessions[0])?.file ?? "";
                root.choose((root.users.find(u => u.id === last[1]) ?? root.users[0])?.id ?? "");
            }
        }
    }

    function choose(id: string): void {
        user = id;
        failed = false;
        begin();
    }

    /** Starts the conversation at once, so that a finger can answer, too. */
    function begin(): void {
        asked = false;
        other = false;
        readable = false;
        waiting = "";
        said = "";
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        if (user)
            again.restart();
    }

    Timer {
        id: again
        interval: 150
        onTriggered: Greetd.createSession(root.user)
    }

    function answer(text: string): void {
        if (busy || !user)
            return;
        busy = true;
        failed = false;
        if (asked) {
            asked = false;
            Greetd.respond(text);
        } else {
            waiting = text;
            if (Greetd.state === GreetdState.Inactive && !again.running)
                Greetd.createSession(user);
        }
    }

    Connections {
        target: Greetd

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (!responseRequired) {
                root.said = message;
                return;
            }
            if (root.waiting) {
                const text = root.waiting;
                root.waiting = "";
                Greetd.respond(text);
                return;
            }
            root.other = !/passwor[dt]|passphrase/i.test(message);
            root.readable = echoResponse;
            root.said = root.other ? message : "";
            root.busy = false;
            root.asked = true;
        }

        function onAuthFailure(message: string): void {
            const typed = root.busy;
            root.busy = false;
            root.failed = typed;
            if (typed)
                root.wrong();
            root.begin();
        }

        function onError(error: string): void {
            root.busy = false;
            root.said = error;
            root.begin();
        }

        function onReadyToLaunch(): void {
            const s = root.sessionNow;
            if (!s) {
                root.said = "There is no desktop to start in /usr/share/wayland-sessions";
                return;
            }
            Quickshell.execDetached(["sh", "-c", 'umask 077; printf "last\\t%s\\t%s\\n" "$1" "$2" > "$3/last"', "sh", root.user, s.file, root.memory]);
            const desktops = s.desktops.split(";").filter(d => d).join(":");
            // %f and the like are for files to open. greetd gives the line to /bin/sh. It starts your
            // login shell, so that what you set in .bash_profile or .zprofile counts on the desktop, too.
            // Desktops keep their own logs, and the console should stay black
            const command = `exec ${s.command.replace(/ %[a-zA-Z]\b/g, "")}`.replace(/'/g, "'\\''");
            Greetd.launch([`"\${SHELL:-/bin/sh}" -l -c '${command}' >/dev/null 2>&1`], ["XDG_SESSION_TYPE=wayland", ...(desktops ? [`XDG_CURRENT_DESKTOP=${desktops}`, `XDG_SESSION_DESKTOP=${desktops.split(":")[0]}`] : [])], true);
        }
    }

    // ----- nobody there -----

    IdleTimer {
        after: 300
        onIsIdleChanged: Hyprland.dispatch(`hl.dsp.dpms({ action = "${isIdle ? "off" : "on"}" })`)
    }

    // ----- on every screen, the form only on the first -----

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            readonly property bool first: modelData === Quickshell.screens[0]

            screen: modelData
            color: Theme.surface
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aether-login"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: first ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            anchors {
                left: true
                right: true
                top: true
                bottom: true
            }

            Loader {
                anchors.fill: parent
                active: picture.status !== Image.Ready
                sourceComponent: DrawnWallpaper {
                    kind: mine.drawing || "hills"
                }
            }
            Image {
                id: picture
                anchors.fill: parent
                source: mine.wallpaper ? `file://${root.look}/wallpaper` : ""
                sourceSize: win.width > 0 ? Qt.size(win.width, win.height) : undefined
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: !Config.lock.blurWallpaper
            }
            MultiEffect {
                anchors.fill: parent
                visible: Config.lock.blurWallpaper && picture.status === Image.Ready
                source: picture
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                autoPaddingEnabled: false
            }
            Rectangle {
                anchors.fill: parent
                color: Theme.alpha(Theme.surface, 0.45)
            }
            Loader {
                anchors.fill: parent
                active: win.first
                sourceComponent: LoginForm {
                    main: root
                    face: mine.face && mine.owner === root.user ? `file://${root.look}/face` : ""
                }
            }
        }
    }

    // The pictures of the one who installed it
    Process {
        id: mine
        property bool wallpaper: false
        property bool face: false
        property string owner: ""
        property string drawing: ""
        running: true
        command: ["sh", "-c", 'stat -c %U "$1"; for f in wallpaper face; do [ -s "$1/$f" ] && echo $f; done; sed "s/^/drawing /" "$1/drawing"', "sh", root.look]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                mine.owner = lines[0];
                mine.wallpaper = lines.includes("wallpaper", 1);
                mine.face = lines.includes("face", 1);
                mine.drawing = (lines.find(l => l.startsWith("drawing ")) ?? "").slice(8);
            }
        }
    }
}
