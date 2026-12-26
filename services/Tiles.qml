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

    readonly property var all: [
        { id: "wifi", name: "Wi-Fi", icon: () => cable() ? "lan" : Network.other ? "cell_tower" : Icons.wifi(Network.strength, Network.connected), label: () => Network.ssid || (cable() ? "Ethernet" : "Wi-Fi"),
            sub: () => Network.portal ? "Wants a login" : Network.connected ? "Connected" : Network.wifiEnabled ? "On" : "Off", on: () => Network.wifiEnabled, run: () => Network.toggleWifi(), page: "wifi" },
        { id: "bluetooth", name: "Bluetooth", when: () => BluetoothSvc.available, icon: () => BluetoothSvc.connectedCount > 0 ? "bluetooth_connected" : "bluetooth",
            sub: () => !BluetoothSvc.powered ? "Off" : BluetoothSvc.connectedCount === 1 ? BluetoothSvc.devices.find(d => d.connected).name : BluetoothSvc.connectedCount ? `${BluetoothSvc.connectedCount} connected` : "On",
            on: () => BluetoothSvc.powered, run: () => BluetoothSvc.togglePower(), page: "bluetooth" },
        { id: "dnd", name: "Do not disturb", icon: () => Notifs.dnd ? "notifications_off" : "notifications", sub: () => Notifs.dndUntil ? `Until ${Qt.formatTime(new Date(Notifs.dndUntil), "hh:mm")}` : Notifs.dnd ? "On" : Notifs.quiet ? "On for now" : "Off",
            on: () => Notifs.dnd, run: () => Notifs.toggleDnd(), page: "dnd" },
        { id: "keepAwake", name: "Keep awake", icon: () => "coffee", sub: () => Idle.keepAwake ? "Until you turn it off" : "Off", on: () => Idle.keepAwake, run: () => Idle.keepAwake = !Idle.keepAwake },
        { id: "vpn", name: "VPN", icon: () => Vpn.active ? "vpn_lock" : "vpn_key", sub: () => Vpn.names || "Off", on: () => Vpn.active, run: () => Vpn.list.length === 1 || Vpn.active ? Vpn.toggle(Vpn.list.find(v => v.on) ?? Vpn.list[0]) : Visibilities.open("controlcenter", "vpn"), page: "vpn" },
        { id: "hotspot", name: "Hotspot", when: () => Hotspot.possible, icon: () => "wifi_tethering", sub: () => Hotspot.busy ? "One moment…" : Hotspot.on ? Hotspot.name : "Off", on: () => Hotspot.on, run: () => Hotspot.toggle(), page: "hotspot" },
        { id: "airplane", name: "Airplane mode", icon: () => "travel", sub: () => Network.airplane ? "Everything off" : "Off", on: () => Network.airplane, run: () => Network.toggleAirplane() },
        { id: "phone", name: "Phone", when: () => Phone.installed, icon: () => "smartphone", sub: () => { const p = Phone.list.find(p => p.here && p.paired); return p ? `${p.name}${p.battery >= 0 ? `, ${p.battery}%` : ""}` : "Not here"; }, on: () => Phone.list.some(p => p.here && p.paired), run: () => Visibilities.open("controlcenter", "phone"), page: "phone" },
        { id: "chargeLimit", name: "Stop charging early", when: () => Battery.canLimit, icon: () => "battery_change", sub: () => Battery.limited ? `At ${Battery.limitAt}%` : "Off", on: () => Battery.limited, run: () => Battery.setLimit(!Battery.limited) },
        { id: "keyboard", name: "On-screen keyboard", icon: () => "keyboard_alt", sub: () => ScreenKeyboard.open ? "Shown" : "Hidden", on: () => ScreenKeyboard.open, run: () => ScreenKeyboard.toggle() },
        { id: "tabletMode", name: "Tablet mode", icon: () => "tablet", sub: () => Tablet.on ? "On" : "Off", on: () => Tablet.on, run: () => Tablet.toggle() },
        { id: "touchpad", name: "Touchpad", when: () => Touchpad.available, icon: () => Touchpad.on ? "touchpad_mouse" : "touchpad_mouse_off", sub: () => Touchpad.on ? "On" : Touchpad.manual === undefined ? "Off, there is a mouse" : "Off", on: () => Touchpad.on, run: () => Touchpad.toggle() },
        { id: "autoBrightness", name: "Auto brightness", when: () => AutoBrightness.available, icon: () => "brightness_auto", sub: () => Config.power.autoBrightness ? "Like the room" : "Off", on: () => Config.power.autoBrightness, run: () => Config.power.autoBrightness = !Config.power.autoBrightness },
        { id: "autoRotate", name: "Auto-rotate", when: () => ScreenRotation.available, icon: () => Icons.rotation(ScreenRotation.orientation, ScreenRotation.auto), sub: () => ScreenRotation.auto ? "On" : "Locked",
            on: () => ScreenRotation.auto, run: () => ScreenRotation.toggleAuto() },
        { id: "nightLight", name: "Night light", icon: () => "nightlight", sub: () => NightLight.on ? `${NightLight.kelvin} K` : NightLight.when === "off" ? "Off" : NightLight.when === "sun" ? "After sunset" : "Later", on: () => NightLight.on, run: () => NightLight.toggle() },
        { id: "darkMode", name: "Dark colors", icon: () => Theme.isDark ? "dark_mode" : "light_mode", sub: () => Config.appearance.dayNight !== "off" ? "By the time of day" : Theme.isDark ? "On" : "Off", on: () => Theme.isDark, run: () => Schemes.toggleDark() },
        { id: "modes", name: "Modes", icon: () => OwnModes.current?.symbol || "tune", label: () => OwnModes.active || "Modes", sub: () => OwnModes.active ? "On" : OwnModes.list.length ? "None is on" : "Make one", on: () => OwnModes.active !== "",
            run: () => OwnModes.active ? OwnModes.stop() : Visibilities.open("controlcenter", "modes"), page: "modes" },
        { id: "callLight", name: "Light for calls", icon: () => "wb_iridescent", on: () => Capture.light, run: () => Capture.light = !Capture.light },
        { id: "gameMode", name: "Game mode", icon: () => "sports_esports", sub: () => Modes.game ? "Everything for speed" : "Off", on: () => Modes.game, run: () => Modes.game = !Modes.game },
        { id: "focusMode", name: "Focus mode", icon: () => "center_focus_strong", sub: () => Modes.focus ? "Only this window" : "Off", on: () => Modes.focus, run: () => Modes.focus = !Modes.focus },
        { id: "mic", name: "Microphone", when: () => Audio.source !== null, icon: () => Audio.micMuted ? "mic_off" : "mic", sub: () => Audio.micMuted ? "Off" : "On", on: () => !Audio.micMuted, run: () => Audio.toggleMicMute(), page: "sound" },
        { id: "record", name: "Record the screen", icon: () => Recorder.active ? "stop_circle" : "screen_record", sub: () => Recorder.active ? Recorder.time : "Off", on: () => Recorder.active,
            run: () => { if (Recorder.active) Recorder.stop(); else { Visibilities.close("controlcenter"); Recorder.start("", ""); } } }
    ]

    function cable(): bool {
        return Network.ethernet && !Network.ssid;
    }

    function find(id: string): var {
        return all.find(t => t.id === id) ?? Plugins.tiles.find(t => t.id === id) ?? null;
    }

    readonly property var shown: Config.controlcenter.tiles.map(id => find(id)).filter(t => t && (!t.when || t.when()))
    readonly property var others: [...all, ...Plugins.tiles].filter(t => !Config.controlcenter.tiles.includes(t.id) && (!t.when || t.when()))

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
