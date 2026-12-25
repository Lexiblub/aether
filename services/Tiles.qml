pragma Singleton
import Quickshell
import QtQuick
import qs.config
import qs.utils

/**
 * The tiles of the control center. Config.controlcenter.tiles says which ones and in what
 * order. The functions run inside of bindings, so a tile is always up to date.
 *
 *   on      lit up                    sub     the small line below the name
 *   run     a click                   page    a list that unfolds: "wifi", "bluetooth", "sound"...
 *   when    leaves it out on a laptop where it cannot work
 */
Singleton {
    id: root

    readonly property list<var> all: [
        { id: "wifi", name: "Wi-Fi", icon: () => cable() ? "lan" : Icons.wifi(Network.strength, Network.connected), label: () => Network.ssid || (cable() ? "Ethernet" : "Wi-Fi"),
            sub: () => Network.connected ? "Connected" : Network.wifiEnabled ? "On" : "Off", on: () => Network.wifiEnabled, run: () => Network.toggleWifi(), page: "wifi" },
        { id: "bluetooth", name: "Bluetooth", when: () => BluetoothSvc.available, icon: () => BluetoothSvc.connectedCount > 0 ? "bluetooth_connected" : "bluetooth",
            sub: () => !BluetoothSvc.powered ? "Off" : BluetoothSvc.connectedCount === 1 ? BluetoothSvc.devices.find(d => d.connected).name : BluetoothSvc.connectedCount ? `${BluetoothSvc.connectedCount} connected` : "On",
            on: () => BluetoothSvc.powered, run: () => BluetoothSvc.togglePower(), page: "bluetooth" },
        { id: "dnd", name: "Do not disturb", icon: () => Notifs.dnd ? "notifications_off" : "notifications", sub: () => Notifs.dndUntil ? `Until ${Qt.formatTime(new Date(Notifs.dndUntil), "hh:mm")}` : Notifs.dnd ? "On" : Notifs.quiet ? "On for now" : "Off",
            on: () => Notifs.dnd, run: () => Notifs.toggleDnd(), page: "dnd" },
        { id: "keepAwake", name: "Keep awake", icon: () => "coffee", sub: () => Idle.keepAwake ? "Until you turn it off" : "Off", on: () => Idle.keepAwake, run: () => Idle.keepAwake = !Idle.keepAwake },
        { id: "autoRotate", name: "Auto-rotate", when: () => ScreenRotation.available, icon: () => Icons.rotation(ScreenRotation.orientation, ScreenRotation.auto), sub: () => ScreenRotation.auto ? "On" : "Locked",
            on: () => ScreenRotation.auto, run: () => ScreenRotation.toggleAuto() },
        { id: "gameMode", name: "Game mode", icon: () => "sports_esports", sub: () => Modes.game ? "Everything for speed" : "Off", on: () => Modes.game, run: () => Modes.game = !Modes.game },
        { id: "focusMode", name: "Focus mode", icon: () => "center_focus_strong", sub: () => Modes.focus ? "Only this window" : "Off", on: () => Modes.focus, run: () => Modes.focus = !Modes.focus },
        { id: "mic", name: "Microphone", when: () => Audio.source !== null, icon: () => Audio.micMuted ? "mic_off" : "mic", sub: () => Audio.micMuted ? "Off" : "On", on: () => !Audio.micMuted, run: () => Audio.toggleMicMute(), page: "sound" },
        { id: "record", name: "Record the screen", icon: () => Recorder.active ? "stop_circle" : "screen_record", sub: () => Recorder.active ? Recorder.time : "Off", on: () => Recorder.active,
            run: () => { if (Recorder.active) Recorder.stop(); else { Visibilities.close("controlcenter"); Recorder.start(); } } }
    ]

    function cable(): bool {
        return Network.ethernet && !Network.ssid;
    }

    function find(id: string): var {
        return all.find(t => t.id === id) ?? null;
    }

    readonly property var shown: Config.controlcenter.tiles.map(id => find(id)).filter(t => t && (!t.when || t.when()))
    readonly property var others: all.filter(t => !Config.controlcenter.tiles.includes(t.id) && (!t.when || t.when()))

    function add(id: string): void {
        Config.controlcenter.tiles = [...Config.controlcenter.tiles, id];
    }

    function remove(id: string): void {
        Config.controlcenter.tiles = Config.controlcenter.tiles.filter(t => t !== id);
    }

    /** Puts a tile in the place of another one. */
    function move(id: string, before: string): void {
        const rest = Config.controlcenter.tiles.filter(t => t !== id);
        const old = Config.controlcenter.tiles.indexOf(id);
        const to = rest.indexOf(before);
        const at = old >= 0 && old <= to ? to + 1 : to;
        Config.controlcenter.tiles = [...rest.slice(0, at), id, ...rest.slice(at)];
    }
}
