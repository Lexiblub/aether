import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    id: page

    property string model: ""
    property string loading: ""
    spacing: Appearance.padding.normal

    Process {
        id: looker
        running: true
        command: [Plugins.path("dictate", "dictate.sh"), "model", Paths.expandHome(Plugins.option("dictate", "model", ""))]
        stdout: StdioCollector {
            onStreamFinished: page.model = text.trim()
        }
    }
    Process {
        id: loader
        command: [Plugins.path("dictate", "dictate.sh"), "load", page.loading]
        onExited: code => {
            if (code !== 0)
                Indicator.say("cloud_off", "Could not load it");
            page.loading = "";
            looker.running = true;
        }
    }

    Note {
        text: page.loading ? "Loading the model. This takes a while." : page.model ? `It uses the model ${Paths.shortenHome(page.model)}.` : "It needs a model of the language. A larger one understands more, and takes longer:"
    }
    Flow {
        Layout.fillWidth: true
        visible: !page.loading
        spacing: Appearance.padding.small
        Repeater {
            model: [{ id: "base-q5_1", name: "Small, 57 MB" }, { id: "small-q5_1", name: "Better, 181 MB" }, { id: "large-v3-turbo-q5_0", name: "Best, 547 MB" }]
            TextButton {
                required property var modelData
                icon: "download"
                text: modelData.name
                onClicked: {
                    page.loading = modelData.id;
                    loader.running = true;
                }
            }
        }
    }
    OptionText {
        label: "Another model"
        placeholder: "The first one found"
        value: Plugins.option("dictate", "model", "")
        onEdited: v => {
            Plugins.setOption("dictate", "model", v);
            looker.running = true;
        }
    }
    OptionText {
        label: "Your language"
        placeholder: "It finds out. Or en, de, fr…"
        value: Plugins.option("dictate", "language", "")
        onEdited: v => Plugins.setOption("dictate", "language", v.trim().toLowerCase())
    }
}
