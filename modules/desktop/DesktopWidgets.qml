import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/** A small window for each widget. Nothing at all if you have none. */
Variants {
    model: {
        const list = [];
        if (!Widgets.arranging)
            Config.desktop.widgets.forEach((w, index) => {
                for (const screen of Quickshell.screens)
                    if (!w.screen || w.screen === screen.name)
                        list.push({ screen, index });
            });
        return list;
    }

    PanelWindow {
        id: win
        required property var modelData

        screen: modelData.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-desktop"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        implicitWidth: Math.max(1, widget.implicitWidth)
        implicitHeight: Math.max(1, widget.implicitHeight)
        anchors { left: true; top: true }
        margins {
            left: Math.round((widget.entry.x ?? 0) * (win.screen.width - width))
            top: Math.round((widget.entry.y ?? 0) * (win.screen.height - height))
        }

        Widget {
            id: widget
            entry: Config.desktop.widgets[win.modelData.index] ?? ({})
        }
    }
}
