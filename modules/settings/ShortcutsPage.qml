import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** Keys for actions and commands. They win over Aether's own ones and over your hyprland.lua. */
ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    property var binds: []        // all that Hyprland has right now
    property var others: []       // what other programs offer: { name: "obs:record", description }

    Component.onCompleted: {
        look();
        Hypr.json("globalshortcuts", list => others = list.filter(s => !s.name.startsWith("aether:")));
    }

    function look(): void {
        Hypr.json("binds", list => binds = list.filter(b => !b.submap));
    }

    Timer {
        id: lookSoon
        interval: 600
        onTriggered: page.look()
    }

    function change(list): void {
        HyprConf.changeNow("binds", list);
        lookSoon.restart();
    }

    /** What these keys do now, except for the entry that asks. */
    function usedBy(keys: string, except: int): string {
        const wanted = KeyNames.prettyKeys(keys);
        const mine = HyprConf.binds.findIndex((b, i) => i !== except && KeyNames.prettyKeys(b.keys ?? "") === wanted);
        if (mine >= 0)
            return Actions.find(HyprConf.binds[mine].action)?.name ?? HyprConf.binds[mine].command;
        const other = binds.find(b => KeyNames.pretty(b) === wanted && !b.description.startsWith(HyprConf.binds[except]?.desc || "\u0000"));
        return other ? other.description.replace(/^Aether: /, "") || KeyNames.what(other.dispatcher) : "";
    }

    readonly property var actions: [{ name: "Run a command", symbol: "terminal", value: "" }, ...Actions.choices().slice(1)]

    SettingsGroup {
        title: "YOUR KEYS"

        Repeater {
            model: HyprConf.binds.length

            ColumnLayout {
                id: row
                required property int index
                readonly property var bind: HyprConf.binds[index] ?? ({})
                readonly property string other: bind.keys ? page.usedBy(bind.keys, index) : ""

                function set(what): void {
                    page.change(HyprConf.binds.map((b, i) => i === index ? Object.assign({}, b, what) : b));
                }

                Layout.fillWidth: true
                spacing: 2
                visible: !row.bind.other        // those have a list of their own

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Appearance.padding.small

                    KeyField {
                        keys: row.bind.keys ?? ""
                        onChosen: k => row.set({ keys: k })
                    }
                    TextButton {
                        id: chooser
                        icon: Actions.find(row.bind.action ?? "")?.symbol ?? "terminal"
                        text: Actions.find(row.bind.action ?? "")?.name ?? "Command"
                        onClicked: menu.open(chooser, page.menuOf(page.actions, row.bind.action ?? "", v => row.set({ action: v })))
                    }
                    StyledTextField {
                        Layout.fillWidth: true
                        visible: !row.bind.action
                        text: row.bind.command ?? ""
                        placeholderText: "Command, such as firefox"
                        onEditingFinished: {
                            if (text !== (row.bind.command ?? ""))
                                row.set({ command: text });
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        visible: !!row.bind.action
                    }
                    IconButton {
                        icon: "delete"
                        onClicked: page.change(HyprConf.binds.filter((b, i) => i !== row.index))
                    }
                }
                Note {
                    visible: row.other !== ""
                    text: `These keys were used for: ${row.other}`
                }
            }
        }
        TextButton {
            icon: "add"
            text: "Add"
            onClicked: page.change([...HyprConf.binds, { keys: "", action: "", command: "" }])
        }
    }

    function menuOf(list, current, run): var {
        return list.map(e => Object.assign({}, e, e.entries ? { entries: menuOf(e.entries, current, run) } : { checked: e.value === current, run: () => run(e.value) }));
    }

    ContextMenu {
        id: menu
    }

    SettingsGroup {
        title: "KEYS FOR OTHER PROGRAMS"
        visible: page.others.length > 0

        Note {
            text: "These programs told Hyprland what they can do on a key press, also while their window is somewhere else."
        }
        Repeater {
            model: page.others

            RowLayout {
                id: offer
                required property var modelData
                readonly property var bind: [...HyprConf.binds].find(b => b.other === modelData.name) ?? null

                function set(keys: string): void {
                    const rest = [...HyprConf.binds].filter(b => b.other !== modelData.name);
                    page.change(keys ? [...rest, { keys, other: modelData.name, desc: `${modelData.name.split(":")[0]}: ${modelData.description || modelData.name.split(":").slice(1).join(":")}` }] : rest);
                }

                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                AppIcon {
                    name: Windows.icon(offer.modelData.name.split(":")[0])
                }
                StyledText {
                    Layout.fillWidth: true
                    text: offer.modelData.description || offer.modelData.name.split(":").slice(1).join(":")
                }
                KeyField {
                    keys: offer.bind?.keys ?? ""
                    onChosen: k => offer.set(k)
                }
                IconButton {
                    icon: "close"
                    opacity: offer.bind ? 1 : 0
                    enabled: offer.bind !== null
                    onClicked: offer.set("")
                }
            }
        }
    }

    SettingsGroup {
        title: "AETHER'S KEYS"

        Note {
            text: "To use other keys for something, add it above. If you do not want the old ones any more, switch them off here."
        }
        Repeater {
            model: page.binds.filter(b => b.description.startsWith("Aether: ") && !b.mouse)

            RowLayout {
                id: line
                required property var modelData
                readonly property string keys: KeyNames.pretty(modelData)

                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                StyledText {
                    Layout.fillWidth: true
                    text: line.modelData.description.slice(8)
                }
                StyledText {
                    text: line.keys
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
                IconButton {
                    icon: "block"
                    iconSize: Appearance.font.large
                    onClicked: {
                        HyprConf.changeNow("unbinds", [...HyprConf.unbinds, page.hyprKeys(line.modelData)]);
                        lookSoon.restart();
                    }
                    Hint {
                        text: "Switch these keys off"
                    }
                }
            }
        }
        Repeater {
            model: HyprConf.unbinds

            RowLayout {
                id: off
                required property string modelData
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: `${KeyNames.prettyKeys(off.modelData)} is switched off`
                    color: Theme.overSurfaceVariant
                }
                IconButton {
                    icon: "undo"
                    onClicked: {
                        HyprConf.changeNow("unbinds", HyprConf.unbinds.filter(k => k !== off.modelData));
                        lookSoon.restart();
                    }
                }
            }
        }
    }

    /** The keys of a bind as hl.unbind() wants them. */
    function hyprKeys(bind): string {
        return [...KeyNames.mods.filter(m => bind.modmask & m[1]).map(m => m[0].toUpperCase()), bind.key || `code:${bind.keycode}`].join(" + ");
    }
}
