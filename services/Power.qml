pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs.config
import qs.utils

/**
 * Power profiles. Switches to power saver when the charger is unplugged, and
 * back to the profile from before when it returns. A profile you pick yourself
 * stays until the charger is plugged in or out.
 */
Singleton {
    id: root

    // Needs power-profiles-daemon, or a stand-in such as tuned-ppd or tlp-pd
    property list<string> profiles: []
    readonly property bool available: profiles.length > 0
    readonly property string profile: name(PowerProfiles.profile)

    readonly property bool saving: Config.power.saverOnBattery && Battery.present && !Battery.pluggedIn
    property bool settled: false

    function name(p: int): string {
        return p === PowerProfile.PowerSaver ? "power-saver" : p === PowerProfile.Performance ? "performance" : "balanced";
    }

    function select(which: string): void {
        PowerProfiles.profile = which === "power-saver" ? PowerProfile.PowerSaver
            : which === "performance" ? PowerProfile.Performance : PowerProfile.Balanced;
    }

    function update(): void {
        if (!settled || !available)
            return;
        if (saving && !memory.pluggedInProfile) {
            memory.pluggedInProfile = profile;
            select("power-saver");
        } else if (!saving && memory.pluggedInProfile) {
            select(memory.pluggedInProfile);
            memory.pluggedInProfile = "";
        }
    }

    onSavingChanged: update()
    onAvailableChanged: update()
    onSettledChanged: update()

    Timer {
        // UPower and the profile daemon answer a moment after the shell starts
        interval: 2000
        running: true
        onTriggered: root.settled = true
    }

    // Survives a restart, so a reboot on battery still returns to your profile
    FileView {
        path: `${Paths.state}/power.json`
        printErrors: false
        onAdapterUpdated: writeAdapter()
        Component.onCompleted: waitForJob()     // before anyone changes a value

        adapter: JsonAdapter {
            id: memory
            property string pluggedInProfile: ""    // "" = not switched by Aether
        }
    }

    Process {
        running: true
        command: ["busctl", "--system", "--json=short", "get-property", "org.freedesktop.UPower.PowerProfiles",
            "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles", "Profiles"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    root.profiles = JSON.parse(text).data.map(p => p.Profile.data);
            }
        }
    }
}
