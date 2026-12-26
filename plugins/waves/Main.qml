import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** Listens to the sound with cava, but only while music plays and somebody can see it. */
Scope {
    id: root

    property var levels: []             // from 0 to 1, one for each of the bars
    property int watchers: 0
    readonly property bool on: watchers > 0 && Players.isPlaying && !Visibilities.locked
        && (Battery.pluggedIn || !Battery.present || Plugins.option("waves", "onBattery", false))

    property Component media: Waves {
        implicitHeight: root.on ? 48 : 0
        watching: Players.isPlaying && Visibilities.current === "media"
    }

    onOnChanged: {
        if (!on)
            levels = [];
    }

    Process {
        running: root.on
        command: ["sh", "-c", 'umask 077; printf "%s" "$2" > "$1" && exec cava -p "$1"', "sh", `${Paths.runtime}/aether-waves.conf`,
            "[general]\nframerate = 30\nbars = 32\n[input]\nmethod = pipewire\nsource = auto\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nchannels = mono\n[smoothing]\nnoise_reduction = 60\n"]
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";").slice(0, 32).map(n => n / 100)
        }
    }
}
