import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    Component.onCompleted: AppLook.look()

    /** "Inter Bold 11" as ["Inter Bold", 11] */
    function parts(font: string): var {
        const m = (font ?? "").match(/^(.*?),?\s+([\d.]+)$/);
        return m ? [m[1], parseFloat(m[2])] : [font || "", 11];
    }

    // The menu of a long list: by first letter
    function menu(list): var {
        if (list.length < 25)
            return list.map(f => ({ name: f, value: f }));
        const letters = {};
        for (const f of list) {
            const letter = /[a-z]/i.test(f[0]) ? f[0].toUpperCase() : "#";
            (letters[letter] = letters[letter] ?? []).push({ name: f, value: f });
        }
        return Object.keys(letters).sort().map(l => ({ name: `${l}  ·  ${letters[l].length}`, entries: letters[l] }));
    }

    SettingsGroup {
        title: "FONTS OF THE SHELL"

        OptionSelect {
            label: "Text"
            entries: page.menu(AppLook.fonts)
            current: Config.appearance.fontFamily
            onSelected: v => Config.appearance.fontFamily = v
        }
        OptionSelect {
            label: "Code and terminals"
            entries: page.menu(AppLook.monoFonts)
            current: Config.appearance.monoFontFamily
            onSelected: v => Config.appearance.monoFontFamily = v
        }
        OptionSlider {
            label: "Size of the text"
            value: Config.appearance.fontScale
            from: 0.8; to: 1.6; stepSize: 0.05
            fmt: v => `${Math.round(v * 100)}%`
            onMoved: v => Config.appearance.fontScale = v
        }
    }

    component AppFont: ColumnLayout {
        id: font
        property string label: ""
        property string key: ""         // in AppLook.now
        property string what: ""        // for AppLook.set
        property var list: AppLook.fonts
        readonly property var now: page.parts(AppLook.now[key])

        Layout.fillWidth: true
        spacing: 0

        OptionSelect {
            label: font.label
            entries: page.menu(font.list)
            current: font.now[0]
            shown: font.now[0] || "Not set"
            onSelected: v => AppLook.set(font.what, `${v} ${font.now[1]}`)
        }
        OptionSlider {
            label: "Its size"
            value: font.now[1]
            from: 7; to: 20; stepSize: 0.5
            fmt: v => `${v}`
            onMoved: v => AppLook.set(font.what, `${font.now[0]} ${v}`)
        }
    }

    SettingsGroup {
        title: "FONTS OF APPS"

        Note {
            text: "For GTK apps. Qt apps have their own in qt6ct."
        }
        AppFont {
            label: "Text"
            key: "font-name"
            what: "font"
        }
        AppFont {
            label: "Code"
            key: "monospace-font-name"
            what: "mono"
            list: AppLook.monoFonts
        }
        OptionSlider {
            label: "All text larger or smaller"
            value: parseFloat(AppLook.now["text-scaling-factor"]) || 1
            from: 0.7; to: 2; stepSize: 0.05
            fmt: v => `${Math.round(v * 100)}%`
            onMoved: v => AppLook.set("scale", `${v.toFixed(2)}`)
        }
    }

    SettingsGroup {
        title: "POINTER"

        OptionSelect {
            label: "Look of the pointer"
            entries: AppLook.cursors.map(c => ({ name: c, value: c }))
            current: Config.appearance.cursorTheme || AppLook.now["cursor-theme"] || ""
            onSelected: v => AppLook.setCursor(v, Config.appearance.cursorSize)
        }
        OptionSlider {
            label: "Size of the pointer"
            value: Config.appearance.cursorSize
            from: 16; to: 96; stepSize: 4
            fmt: v => `${Math.round(v)}px`
            onMoved: v => AppLook.setCursor(Config.appearance.cursorTheme || AppLook.now["cursor-theme"] || "Adwaita", Math.round(v))
        }
        Note {
            text: "Apps that are open keep the old one until they start again."
        }
    }

    SettingsGroup {
        title: "ICONS"

        OptionSelect {
            label: "Icons of apps and files"
            entries: AppLook.icons.map(c => ({ name: c, value: c }))
            current: Config.appearance.iconTheme || AppLook.now["icon-theme"] || ""
            onSelected: v => AppLook.setIcons(v)
        }
        RowLayout {
            spacing: Appearance.padding.larger
            Repeater {
                model: ["folder", "firefox", "utilities-terminal", "text-x-generic", "image-x-generic", "preferences-system"]
                AppIcon {
                    required property string modelData
                    name: modelData
                    size: 36
                }
            }
        }
        TextButton {
            text: "Use them in the shell, too"
            icon: "refresh"
            onClicked: Actions.run("restartShell", "")
        }
    }
}
