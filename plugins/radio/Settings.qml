import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    readonly property var stations: Plugins.option("radio", "stations", Plugins.mains.radio?.first ?? [])
    property var found: []
    property string status: ""

    spacing: Appearance.padding.small

    OptionList {
        label: "Stations"
        items: page.stations
        fields: [{ key: "name", placeholder: "Name", part: 2 }, { key: "address", placeholder: "https://…", part: 3 }]
        onEdited: list => Plugins.setOption("radio", "stations", list)
    }

    StyledTextField {
        id: field
        Layout.fillWidth: true
        placeholderText: "Find more, for example: jazz, bayern, news"
        onAccepted: {
            page.status = "Searching…";
            page.found = [];
            search.running = false;
            search.running = true;
        }
    }
    StyledText {
        text: page.status || "Asks radio-browser.info, a free directory, when you press Enter"
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
    }

    Process {
        id: search
        command: ["curl", "-fsS", "--max-time", "12", "--proto", "=https", "-A", "Aether", "-G", "https://all.api.radio-browser.info/json/stations/search",
            "--data-urlencode", `name=${field.text}`, "-d", "limit=12&hidebroken=true&order=clickcount&reverse=true"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.found = JSON.parse(text).filter(s => /^https?:/.test(s.url_resolved)).map(s => ({ name: `${s.name}`.trim(), address: s.url_resolved, desc: [s.country, s.tags?.split(",").slice(0, 3).join(", ")].filter(t => t).join("  ·  ") }));
                    page.status = page.found.length ? "" : "Nothing found";
                } catch (e) {}
            }
        }
        onExited: code => {
            if (code !== 0)
                page.status = "The directory does not answer";
        }
    }

    Repeater {
        model: page.found

        RowLayout {
            id: row
            required property var modelData
            Layout.fillWidth: true

            IconButton {
                icon: "play_arrow"
                onClicked: Plugins.mains.radio?.play(row.modelData)
            }
            ColumnLayout {
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.name
                }
                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.desc
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
            IconButton {
                icon: page.stations.some(s => s.address === row.modelData.address) ? "check" : "add"
                onClicked: {
                    if (!page.stations.some(s => s.address === row.modelData.address))
                        Plugins.setOption("radio", "stations", [...page.stations, { name: row.modelData.name, address: row.modelData.address }]);
                }
            }
        }
    }
}
