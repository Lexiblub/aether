import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets
import "../../utils/Fuzzy.js" as Fuzzy

Panel {
    id: win

    name: "launcher"
    anchors.top: true
    margins.top: Math.round(room * (ScreenKeyboard.height ? 0.04 : 0.14))
    implicitWidth: Config.launcher.width + (looksInside ? preview.wide + padding : 0)
    implicitHeight: Math.min(Math.max(layout.implicitHeight, looksInside ? 440 * Appearance.scale : 0) + padding * 2, room - margins.top - 20)
    card.color: Theme.panel(Theme.surfaceContainer)

    property int selected: 0
    property string typed: ""       // what is searched for: the field's text, see catchUp()
    property var moreOf: null       // the result whose further actions are shown
    readonly property bool isMenu: menu.folder !== ""
    // While you search files, or in what you copied, it shows what is in them
    readonly property var chosen: moreOf ?? results[selected] ?? null
    readonly property bool looksInside: Config.launcher.preview && !isMenu && (moreOf ? moreOf.look !== undefined : sources.mode.key === "/" || sources.mode.key === ";")
        && (screen?.width ?? 0) > Config.launcher.width + preview.wide + 80
    readonly property var results: {
        const list = isMenu ? menu.items : moreOf ? moreOf.more() : [];
        if (!isMenu && !moreOf)
            return sources.results;
        return typed ? Fuzzy.filter(typed, list, r => [r.name, "", r.desc], 200) : list;
    }

    onVisibleChanged: visible ? opened() : cleanUp()
    Component.onCompleted: {
        if (visible)
            opened();
    }
    Connections {
        target: Visibilities
        function onArgChanged(): void {
            // Opened for something else while it was open
            if (win.visible && Visibilities.launcher && Visibilities.arg) {
                win.cleanUp();
                win.opened();
            }
        }
    }
    onResultsChanged: selected = Math.max(0, Math.min(selected, results.length - 1))

    function opened(): void {
        moreOf = null;
        selected = 0;
        menu.folder = Visibilities.arg.startsWith("menu:") ? Visibilities.arg.slice(5) : "";
        field.text = isMenu ? "" : Visibilities.arg;
        catchUp();
        field.forceActiveFocus();
    }

    // The search waits until no more letters do. So a slow laptop searches once for all of them, not once for each,
    // and does not fall behind. Whatever uses the list calls this first: it could still fit to the letters before
    function catchUp(): void {
        typed = field.text;
    }

    function pick(): var {
        catchUp();
        return results[selected];
    }

    function step(by: int): void {
        catchUp();
        if (results.length)
            selected = (selected + by + results.length) % results.length;
    }

    function cleanUp(): void {
        if (isMenu)
            menu.answer("");
        Quickshell.execDetached(["sh", "-c", 'rm -f "$1"/aether-clip-* "$1"/aether-look-*', "sh", Paths.runtime]);
    }

    function activate(result): void {
        if (!result)
            return;
        if (result.menu)
            return showMore(result);
        if (result.stay) {
            result.run();
            moreOf = null;
            field.text = result.next ?? field.text;
            return;
        }
        if (result.key && !result.key.startsWith("app:"))
            Usage.count(result.key);
        if (!result.later) {
            result.run();
            Visibilities.close("launcher");
            return;
        }
        // It opens something itself, or needs the launcher out of the way
        Visibilities.close("launcher");
        result.run();
    }

    function showMore(result): void {
        if (!result?.more || moreOf)
            return;
        moreOf = Object.assign(result, { query: field.text, row: selected });
        field.text = "";
        catchUp();
        selected = 0;
    }

    function back(): void {
        const { query, row } = moreOf;
        field.text = query;
        catchUp();
        moreOf = null;
        selected = Math.max(0, Math.min(row, results.length - 1));
    }

    function leave(): void {
        moreOf ? back() : Visibilities.close("launcher");
    }

    Sources {
        id: sources
        query: win.moreOf || win.isMenu ? "" : win.typed
        active: win.visible
        onSuggest: text => field.text = text
    }

    // ----- a choice for a script: see 'aether menu' -----

    QtObject {
        id: menu

        property string folder: ""
        readonly property string prompt: promptFile.text().trim()
        readonly property var items: itemsFile.text().split("\n").filter(l => l).map(l => ({ name: l, symbol: "chevron_right", run: () => answer(l) }))

        function answer(text: string): void {
            Quickshell.execDetached(["sh", "-c", 'printf %s "$1" > "$2/answer"', "sh", text, folder]);
            folder = "";
        }
    }

    FileView {
        id: promptFile
        path: menu.folder ? `${menu.folder}/prompt` : ""
        printErrors: false
    }

    FileView {
        id: itemsFile
        path: menu.folder ? `${menu.folder}/items` : ""
        blockLoading: true
        printErrors: false
    }

    Loader {
        id: preview

        readonly property int wide: Math.round(340 * Appearance.scale)

        anchors.right: parent.right
        width: wide
        height: parent.height
        active: win.looksInside
        source: active ? "Preview.qml" : ""

        Binding {
            target: preview.item
            property: "file"
            value: win.chosen?.look ?? ""
            when: preview.status === Loader.Ready
        }
        Binding {
            target: preview.item
            property: "copy"
            value: win.chosen?.lookCopy ?? 0
            when: preview.status === Loader.Ready
        }
    }

    ColumnLayout {
        id: layout
        width: parent.width - (win.looksInside ? preview.wide + win.padding : 0)
        spacing: Appearance.padding.normal

        RowLayout {
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: win.moreOf ? "arrow_back" : win.isMenu ? "list" : sources.mode.symbol
                color: Theme.primary

                TapHandler {
                    enabled: win.moreOf !== null
                    onTapped: win.back()
                }
            }

            TextInput {
                id: field
                Layout.fillWidth: true
                color: Theme.overSurface
                selectionColor: Theme.primary
                selectedTextColor: Theme.overPrimary
                font.family: Appearance.font.family
                font.pixelSize: Appearance.font.large
                clip: true
                onTextChanged: {
                    win.selected = 0;
                    Qt.callLater(win.catchUp);
                }
                onActiveFocusChanged: ScreenKeyboard.follow(activeFocus)

                Keys.onUpPressed: win.step(-1)
                Keys.onDownPressed: win.step(1)
                Keys.onTabPressed: win.step(1)
                Keys.onBacktabPressed: win.step(-1)
                Keys.onReturnPressed: win.activate(win.pick())
                Keys.onEnterPressed: win.activate(win.pick())
                Keys.onRightPressed: event => {
                    if (cursorPosition === text.length)
                        win.showMore(win.pick());
                    else
                        event.accepted = false;
                }
                Keys.onLeftPressed: event => {
                    if (win.moreOf && !text)
                        win.back();
                    else
                        event.accepted = false;
                }
                Keys.onPressed: event => {
                    const page = { [Qt.Key_PageDown]: 1, [Qt.Key_PageUp]: -1 }[event.key];
                    if (page) {
                        win.catchUp();
                        win.selected = Math.max(0, Math.min(win.results.length - 1, win.selected + page * Config.launcher.maxResults));
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backspace && !text && win.moreOf) {
                        win.back();
                        event.accepted = true;
                    } else if (event.modifiers & Qt.AltModifier && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                        win.catchUp();
                        win.activate(win.results[event.key - Qt.Key_1]);
                        event.accepted = true;
                    }
                }

                StyledText {
                    width: parent.width
                    visible: !field.text || !win.moreOf && !win.isMenu && field.text.trim() === sources.mode.key
                    leftPadding: sources.mode.key && !win.moreOf ? field.cursorRectangle.x + 8 : 0
                    text: win.moreOf ? win.moreOf.name : win.isMenu ? menu.prompt || "Choose" : sources.mode.hint
                    color: Theme.overSurfaceVariant
                    font.pixelSize: Appearance.font.large
                }
            }
        }

        // What the launcher can search. A tap is as good as typing the character.
        ListView {
            Layout.fillWidth: true
            visible: !win.moreOf && !win.isMenu && Config.launcher.showModes
            implicitHeight: 32
            orientation: ListView.Horizontal
            spacing: Appearance.padding.small
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: sources.modes
            currentIndex: sources.modes.findIndex(m => m.key === sources.mode.key)
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: StyledRect {
                id: chip

                required property var modelData
                readonly property bool active: modelData.key === sources.mode.key

                width: chipRow.implicitWidth + Appearance.padding.normal * 2
                height: 32
                radius: Appearance.rounding.full
                color: active ? Theme.secondaryContainer : "transparent"

                StateLayer {
                    onClicked: {
                        field.text = chip.active ? "" : chip.modelData.key + (chip.modelData.key ? "" : sources.needle);
                        field.forceActiveFocus();
                    }
                }

                RowLayout {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        text: chip.modelData.symbol
                        font.pixelSize: Appearance.font.large
                        color: chip.active ? Theme.overSecondaryContainer : Theme.overSurfaceVariant
                    }
                    StyledText {
                        visible: chip.active
                        text: chip.modelData.name
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSecondaryContainer
                    }
                    StyledText {
                        visible: !chip.active && chip.modelData.key !== ""
                        text: chip.modelData.key
                        font.family: Appearance.font.mono
                        font.pixelSize: Appearance.font.small
                        color: Theme.outline
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.outlineVariant
        }

        ListView {
            id: list

            readonly property int rowHeight: Math.round(48 * Appearance.scale)

            Layout.fillWidth: true
            implicitHeight: Math.min(count, Config.launcher.maxResults, Math.floor((win.room - 170) / rowHeight)) * rowHeight
            visible: count > 0
            clip: true
            model: Rows {
                of: win.results
            }
            cacheBuffer: rowHeight
            boundsBehavior: Flickable.StopAtBounds

            function follow(): void {
                positionViewAtIndex(win.selected, ListView.Contain);
            }

            Connections {
                target: win
                function onSelectedChanged(): void {
                    list.follow();
                }
                function onResultsChanged(): void {
                    Qt.callLater(list.follow);
                }
            }

            delegate: ResultRow {
                required property int index

                width: list.width
                height: list.rowHeight
                result: win.results[index] ?? ({ name: "" })
                sel: index === win.selected
                hasMore: !!result.more && !win.moreOf
                onChosen: win.activate(result)
                onMore: win.showMore(result)
            }
        }

        StyledText {
            visible: win.results.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.margins: Appearance.padding.large
            text: !win.typed ? "Nothing here yet" : "Nothing found"
            color: Theme.overSurfaceVariant
        }
    }
}
