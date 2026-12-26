pragma Singleton
import Quickshell
import QtQuick
import qs.config

/** Things that lie on the desktop, below the windows: a clock, the weather, your to-do list... */
Singleton {
    id: root

    property bool arranging: false      // you are moving them around

    readonly property var types: [
        { id: "clock", name: "Clock", icon: "schedule", file: "ClockWidget.qml", styles: { "": "Digits", stacked: "Large digits", analog: "Hands" } },
        { id: "month", name: "Calendar", icon: "calendar_month", file: "MonthWidget.qml", card: true },
        { id: "agenda", name: "Next events", icon: "event", file: "AgendaWidget.qml", card: true },
        { id: "countdown", name: "Days until", icon: "event_upcoming", file: "CountdownWidget.qml", card: true, ask: { key: "text", label: "Until when", hint: "14 July holidays" } },
        { id: "weather", name: "Weather", icon: "partly_cloudy_day", file: "WeatherWidget.qml", when: () => Config.weather.enabled },
        { id: "todo", name: "To-do list", icon: "checklist", file: "TodoWidget.qml", card: true },
        { id: "note", name: "Note", icon: "sticky_note_2", file: "NoteWidget.qml", card: true },
        { id: "media", name: "Music", icon: "music_note", file: "MediaWidget.qml", card: true },
        { id: "system", name: "Processor and memory", icon: "monitoring", file: "SystemWidget.qml", card: true },
        { id: "picture", name: "Picture", icon: "image", file: "PictureWidget.qml", ask: { key: "path", label: "Picture" } },
        { id: "command", name: "Output of a command", icon: "terminal", file: "CommandWidget.qml", card: true, ask: { key: "command", label: "Command" } }
    ]
    readonly property var usable: [...types.filter(t => !t.when || t.when()), ...Plugins.widgets]

    function type(id: string): var {
        return types.find(t => t.id === id) ?? Plugins.widgets.find(t => t.id === id) ?? null;
    }

    function add(id: string, screen: string): void {
        const kind = type(id);
        // Not on top of another one
        const n = Config.desktop.widgets.length;
        Config.desktop.widgets = [...Config.desktop.widgets, { type: id, screen, x: 0.5, y: Math.min(0.9, 0.3 + (n % 5) * 0.12), size: 1, card: kind.card ?? false }];
    }

    function change(index: int, what): void {
        Config.desktop.widgets = Config.desktop.widgets.map((w, i) => i === index ? Object.assign({}, w, what) : w);
    }

    function remove(index: int): void {
        Config.desktop.widgets = Config.desktop.widgets.filter((w, i) => i !== index);
    }
}
