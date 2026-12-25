import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Your day: calendar and to-do, timers, notes, weather, screen time. */
Panel {
    id: win

    name: "dashboard"
    nextToBar: true
    implicitWidth: Math.min(820, (screen?.width ?? 1200) - 80)
    implicitHeight: Math.min(600, (screen?.height ?? 800) - 40)

    readonly property var tabs: [
        { id: "", name: "Today", icon: "calendar_today", file: "TodayTab.qml" },
        { id: "timers", name: "Timers", icon: "timer", file: "TimersTab.qml" },
        { id: "notes", name: "Notes", icon: "sticky_note_2", file: "NotesTab.qml" },
        { id: "weather", name: "Weather", icon: "partly_cloudy_day", file: "WeatherTab.qml", when: Config.weather.enabled },
        { id: "activity", name: "Screen time", icon: "bar_chart", file: "ActivityTab.qml", when: Config.time.screenTime }
    ].filter(t => t.when ?? true)
    readonly property var tab: tabs.find(t => t.id === Visibilities.arg) ?? tabs[0]

    Shortcut {
        sequences: ["Ctrl+Tab", "Ctrl+PgDown"]
        onActivated: Visibilities.arg = win.tabs[(win.tabs.indexOf(win.tab) + 1) % win.tabs.length].id
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            Repeater {
                model: win.tabs

                TextButton {
                    required property var modelData
                    kind: win.tab.id === modelData.id ? "tonal" : "plain"
                    icon: modelData.icon
                    text: modelData.name
                    onClicked: Visibilities.arg = modelData.id
                }
            }
            Item {
                Layout.fillWidth: true
            }
            IconButton {
                icon: "settings"
                iconSize: Appearance.font.large
                onClicked: Visibilities.open("settings", "time")
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            source: win.tab.file
        }
    }
}
