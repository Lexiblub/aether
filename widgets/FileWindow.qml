import Quickshell
import Quickshell.Io
import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import qs.config
import qs.services
import qs.utils

/** The window behind FilePicker: places on the left, what is in the folder on the right. */
FloatingWindow {
    id: win

    property string what: ""            // what the file is for
    property var kinds: []              // such as ["Pictures (*.png *.jpg)"]. None = every file
    property bool folderOnly: false

    signal finished(string path)        // "" = you did not choose anything

    property bool answered: false
    function finish(path: string): void {
        if (answered)
            return;
        answered = true;
        memory.save({ folder: place, hidden: showHidden });
        finished(path);
    }

    title: "Aether Files"
    implicitWidth: 900
    implicitHeight: 600
    color: Theme.surface
    visible: true
    onVisibleChanged: {
        if (!visible)
            finish("");
    }

    StateFile {
        id: memory
        name: "files"
        value: ({})
    }

    property string place: ""           // the folder that you see
    property bool showHidden: false
    property bool every: false          // files of other kinds, too
    property string chosen: ""
    readonly property var patterns: kinds.join(" ").match(/\*[^\s)]*/g) ?? []

    Component.onCompleted: Qt.callLater(() => {
        showHidden = memory.value.hidden ?? false;
        go(memory.value.folder || Paths.home);
        search.forceActiveFocus();
    })

    function plain(location): string {
        return decodeURIComponent(`${location}`.replace(/^file:\/\//, ""));
    }
    function go(path: string): void {
        place = path.length > 1 ? path.replace(/\/+$/, "") : path;
        chosen = "";
        search.clear();
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
    }
    function up(): void {
        const from = place;
        go(place.slice(0, place.lastIndexOf("/")) || "/");
        cameFrom = from;
    }
    property string cameFrom: ""        // the folder to stand on after going up

    // ----- what is there -----

    FolderListModel {
        id: model
        folder: Paths.folderUrl(win.place || "/")
        showDirsFirst: true
        showHidden: win.showHidden
        showFiles: !win.folderOnly
        nameFilters: win.every || !win.patterns.length ? ["*"] : win.patterns
        caseSensitive: false
        onStatusChanged: {
            if (status === FolderListModel.Ready)
                win.read();
        }
        onCountChanged: win.read()
    }

    property var all: []
    function read(): void {
        const list = [];
        for (let i = 0; i < model.count; i++)
            list.push({ name: model.get(i, "fileName"), path: model.get(i, "filePath"), folder: model.get(i, "fileIsDir"), size: model.get(i, "fileSize") });
        all = list;
        const back = cameFrom ? list.findIndex(f => f.path === cameFrom) : -1;
        if (back >= 0)
            grid.currentIndex = back;
        cameFrom = "";
    }
    readonly property var shown: {
        const look = search.typed.trim().toLowerCase();
        return look && !/^[/~]/.test(look) ? all.filter(f => f.name.toLowerCase().includes(look)) : all;
    }

    /** Enter or a double click: into a folder, or done. */
    function take(file): void {
        if (!file)
            return;
        if (file.folder)
            go(file.path);
        else
            finish(file.path);
    }

    // ----- places -----

    readonly property var places: {
        const list = [{ name: "Home", icon: "home", path: Paths.home }];
        const seen = [Paths.home];
        for (const [icon, where] of [["desktop_windows", StandardPaths.DesktopLocation], ["description", StandardPaths.DocumentsLocation],
            ["download", StandardPaths.DownloadLocation], ["music_note", StandardPaths.MusicLocation], ["photo", StandardPaths.PicturesLocation], ["movie", StandardPaths.MoviesLocation]]) {
            const path = plain(StandardPaths.writableLocation(where));
            if (path && !seen.includes(path)) {
                seen.push(path);
                list.push({ name: path.split("/").pop(), icon, path });
            }
        }
        for (const line of bookmarks.text().split("\n")) {
            const [address, ...name] = line.split(" ");
            if (address.startsWith("file:///"))
                list.push({ name: name.join(" ") || plain(address).split("/").pop(), icon: "bookmark", path: plain(address) });
        }
        for (const drive of Drives.list)
            if (drive.mounted)
                list.push({ name: drive.name, icon: "usb", path: drive.mounted });
        list.push({ name: "This laptop", icon: "hard_drive", path: "/" });
        return list;
    }

    FileView {
        id: bookmarks       // the ones of the file manager
        path: `${Quickshell.env("XDG_CONFIG_HOME") || `${Paths.home}/.config`}/gtk-3.0/bookmarks`
        blockLoading: true
        printErrors: false
    }

    Shortcut {
        sequence: "Escape"
        onActivated: search.text ? search.clear() : win.finish("")
    }
    Shortcut {
        sequence: "Ctrl+H"
        onActivated: win.showHidden = !win.showHidden
    }
    Shortcut {
        sequence: "Alt+Up"
        onActivated: win.up()
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        StyledRect {
            Layout.fillHeight: true
            Layout.preferredWidth: 200
            color: Theme.surfaceContainerLow

            ListView {
                anchors.fill: parent
                anchors.margins: Appearance.padding.normal
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: win.places

                delegate: StyledRect {
                    id: spot
                    required property var modelData
                    readonly property bool here: win.place === modelData.path

                    width: ListView.view.width
                    height: 38
                    radius: Appearance.rounding.full
                    color: here ? Theme.primaryContainer : "transparent"

                    StateLayer {
                        onClicked: win.go(spot.modelData.path)
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Appearance.padding.large
                        anchors.rightMargin: Appearance.padding.normal
                        spacing: Appearance.padding.normal
                        MaterialIcon {
                            text: spot.modelData.icon
                            font.pixelSize: Appearance.font.large
                            color: spot.here ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: spot.modelData.name
                            color: spot.here ? Theme.overPrimaryContainer : Theme.overSurface
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.margins: Appearance.padding.large
            spacing: Appearance.padding.normal

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledText {
                    Layout.fillWidth: true
                    text: win.what
                    font.pixelSize: Appearance.font.large
                    font.weight: 600
                }
                IconButton {
                    icon: win.showHidden ? "visibility" : "visibility_off"
                    onClicked: win.showHidden = !win.showHidden
                    Hint {
                        text: win.showHidden ? "Leave out hidden files" : "Show hidden files"
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                IconButton {
                    icon: "arrow_upward"
                    enabled: win.place !== "/"
                    onClicked: win.up()
                }
                // The way to here. If it is long, you see its end
                Item {
                    Layout.fillWidth: true
                    implicitHeight: way.height
                    clip: true
                    Row {
                        id: way
                        x: Math.min(0, parent.width - width)
                        Repeater {
                            model: {
                                const parts = win.place.split("/").filter(p => p);
                                const all = parts.map((p, i) => ({ name: p, path: `/${parts.slice(0, i + 1).join("/")}` }));
                                const home = all.findIndex(w => w.path === Paths.home);
                                return home >= 0 ? [{ name: "Home", path: Paths.home }, ...all.slice(home + 1)] : [{ name: "/", path: "/" }, ...all];
                            }
                            TextButton {
                                required property var modelData
                                kind: "plain"
                                text: modelData.name.length > 22 ? `${modelData.name.slice(0, 20)}…` : modelData.name
                                onClicked: win.go(modelData.path)
                            }
                        }
                    }
                }
                StyledTextField {
                    id: search
                    Layout.preferredWidth: 220
                    placeholderText: "Search, or a path"
                    onTextChanged: grid.currentIndex = 0
                    onTypedChanged: grid.positionViewAtBeginning()
                    Keys.onPressed: event => {
                        const step = ({ [Qt.Key_Down]: () => grid.moveCurrentIndexDown(), [Qt.Key_Up]: () => grid.moveCurrentIndexUp() })[event.key]
                            ?? (text ? null : ({ [Qt.Key_Left]: () => grid.moveCurrentIndexLeft(), [Qt.Key_Right]: () => grid.moveCurrentIndexRight(), [Qt.Key_Backspace]: () => win.up() })[event.key]);
                        if (!step)
                            return;
                        event.accepted = true;
                        catchUp();
                        step();
                        if (event.key === Qt.Key_Backspace)
                            return;     // the files of the other folder are not here yet
                        const file = win.shown[grid.currentIndex];
                        win.chosen = file && !file.folder ? file.path : "";
                    }
                    onAccepted: {
                        catchUp();
                        if (/^[/~]/.test(text.trim()))
                            wayTo.look(text.trim().replace(/^~/, Paths.home));
                        else
                            win.take(win.shown[grid.currentIndex]);
                    }
                }
            }

            GridView {
                id: grid

                readonly property int columns: Math.max(2, Math.floor(width / 150))

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: width / columns
                cellHeight: 132
                keyNavigationEnabled: true
                ScrollBar.vertical: ScrollBar {}
                model: Rows {
                    of: win.shown
                }

                delegate: Item {
                    id: cell

                    required property int index
                    readonly property var file: win.shown[index] ?? ({ name: "", path: "", folder: false })
                    readonly property bool picked: win.chosen !== "" ? win.chosen === file.path : grid.currentIndex === index && search.activeFocus
                    readonly property bool picture: !file.folder && /\.(png|jpe?g|webp|avif|gif|bmp|svg)$/i.test(file.name)

                    width: grid.cellWidth
                    height: grid.cellHeight

                    StyledRect {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: Appearance.rounding.normal
                        color: cell.picked ? Theme.primaryContainer : "transparent"

                        StateLayer {
                            onClicked: {
                                grid.currentIndex = cell.index;
                                if (cell.file.folder)
                                    win.go(cell.file.path);
                                else if (win.chosen === cell.file.path)
                                    win.finish(cell.file.path);
                                else
                                    win.chosen = cell.file.path;
                            }
                        }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Appearance.padding.small
                            spacing: 4

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    visible: thumb.status !== Image.Ready
                                    text: cell.file.folder ? "folder" : Icons.file(cell.file.name.split(".").pop())
                                    fill: cell.file.folder ? 1 : 0
                                    font.pixelSize: 44
                                    color: cell.file.folder ? Theme.primary : Theme.overSurfaceVariant
                                }
                                Image {
                                    id: thumb
                                    anchors.fill: parent
                                    source: cell.picture ? Paths.url(cell.file.path) : ""
                                    sourceSize: Qt.size(260, 180)
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                }
                            }
                            StyledText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideMiddle
                                text: cell.file.name
                                font.pixelSize: Appearance.font.small
                                color: cell.picked ? Theme.overPrimaryContainer : Theme.overSurface
                            }
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: grid.count === 0 && model.status === FolderListModel.Ready
                    text: search.text ? "Nothing with this name" : win.folderOnly ? "No folders in here" : win.patterns.length && !win.every ? "No files of this kind in here" : "Nothing in here"
                    color: Theme.overSurfaceVariant
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                TextButton {
                    visible: win.patterns.length > 0
                    kind: win.every ? "tonal" : "plain"
                    icon: win.every ? "check" : ""
                    text: "All kinds of files"
                    onClicked: win.every = !win.every
                }
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle
                    text: win.folderOnly ? Paths.shortenHome(win.place) : win.chosen.split("/").pop()
                    color: Theme.overSurfaceVariant
                }
                TextButton {
                    kind: "plain"
                    text: "Cancel"
                    onClicked: win.finish("")
                }
                TextButton {
                    kind: "filled"
                    enabled: win.folderOnly || win.chosen !== ""
                    text: win.folderOnly ? "Take this folder" : "Take it"
                    onClicked: win.finish(win.folderOnly ? win.place : win.chosen)
                }
            }
        }
    }

    // A path that you typed: a folder, a file, or nothing
    Process {
        id: wayTo
        function look(path: string): void {
            command = ["sh", "-c", '[ -d "$1" ] && echo "folder $1" && exit; [ -f "$1" ] && echo "file $1"', "sh", path];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const [, kind, path] = text.trim().match(/^(folder|file) (.*)$/) ?? [];
                if (kind === "folder")
                    win.go(path);
                else if (kind === "file" && !win.folderOnly)
                    win.finish(path);
            }
        }
    }
}
