import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "ON BATTERY"
        visible: Battery.present

        OptionToggle {
            label: "Power saver"
            desc: "Switch to the power-saver profile while unplugged, and back when plugged in"
            checked: Config.power.saverOnBattery
            onToggled: v => Config.power.saverOnBattery = v
        }

        Note {
            visible: !Power.available
            text: "This has no effect right now: no program that offers power profiles is running. Install power-profiles-daemon."
        }

        OptionToggle {
            label: "Fewer effects"
            desc: "No blur and no shadows while unplugged. The graphics chip has less to do"
            checked: Config.power.fewerEffects
            onToggled: v => Config.power.fewerEffects = v
        }
        OptionToggle {
            label: "Low battery warnings"
            desc: "At 20%, 10% and 5%"
            checked: Config.power.lowBatteryWarnings
            onToggled: v => Config.power.lowBatteryWarnings = v
        }
    }

    SettingsGroup {
        title: "BATTERY"
        visible: Battery.present
        Component.onCompleted: Battery.lookForLimit()

        OptionToggle {
            enabled: Battery.canLimit
            label: "Stop charging early"
            desc: Battery.canLimit ? `At about ${Battery.limitAt}%. The battery stays healthy for longer if the laptop is plugged in most of the time`
                : "This laptop cannot do that, or its driver does not offer it"
            checked: Battery.limited
            onToggled: v => Battery.setLimit(v)
        }
        BatteryChart {
            Layout.fillWidth: true
        }
        Note {
            visible: text !== ""
            text: Battery.health ? `The battery still holds ${Battery.health} of what it could when it was new.` : ""
        }
    }

    SettingsGroup {
        id: away

        title: "WHEN NOBODY IS THERE"

        component Minutes: OptionSlider {
            from: 0
            to: 60
            stepSize: 1
            fmt: v => v > 0 ? `${Math.round(v)} min` : "Never"
        }

        Note {
            visible: Idle.owner === "you"
            text: "You run hypridle with settings of your own, so it decides about all of this and Aether stays out of the way. To use these settings, remove hypridle from your autostart and log in again."
        }

        Minutes {
            enabled: Idle.active
            label: "Lock"
            value: Config.power.lockAfter
            onMoved: v => Config.power.lockAfter = Math.round(v)
        }

        Minutes {
            enabled: Idle.active
            label: "Turn off the screen"
            value: Config.power.screenOffAfter
            onMoved: v => Config.power.screenOffAfter = Math.round(v)
        }

        Minutes {
            enabled: Idle.active
            visible: Battery.present
            label: "Sleep, on battery"
            value: Config.power.sleepAfterOnBattery
            onMoved: v => Config.power.sleepAfterOnBattery = Math.round(v)
        }

        Minutes {
            enabled: Idle.active
            label: Battery.present ? "Sleep, plugged in" : "Sleep"
            value: Config.power.sleepAfterPluggedIn
            onMoved: v => Config.power.sleepAfterPluggedIn = Math.round(v)
        }

        Note {
            visible: Idle.owner !== "you"
            text: "Videos keep the screen on, and music keeps the laptop awake."
        }
    }

    SettingsGroup {
        title: "THE POWER BUTTON"

        OptionChoice {
            label: "A short press"
            desc: "Holding it for a few seconds always turns the laptop off"
            options: ["menu", "sleep", "system"]
            names: ({ menu: "Opens the power menu", sleep: "Sleep", system: "What the system does" })
            current: Config.power.button
            onSelected: v => Config.power.button = v
        }
    }

    SettingsGroup {
        title: "BRIGHTNESS"
        visible: Brightness.available

        OptionToggle {
            enabled: AutoBrightness.available
            label: "As bright as the room"
            desc: AutoBrightness.available ? "If you change the brightness yourself, it learns from that" : "This laptop has no light sensor, or iio-sensor-proxy is not installed"
            checked: Config.power.autoBrightness
            onToggled: v => Config.power.autoBrightness = v
        }
    }

    SettingsGroup {
        title: "KEYBOARD LIGHT"
        visible: KeyboardLight.available

        OptionSlider {
            label: "Turn off when not in use"
            value: Config.keyboardLight.offAfter
            from: 0; to: 300; stepSize: 10
            fmt: v => v > 0 ? `${Math.round(v)} s` : "Never"
            onMoved: v => Config.keyboardLight.offAfter = Math.round(v)
        }
    }
}
