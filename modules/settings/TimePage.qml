import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    component Minutes: OptionSlider {
        from: 1
        to: 60
        stepSize: 1
        fmt: v => `${Math.round(v)} min`
    }

    // ----- the clock of the system -----

    property var clock: ({})        // what timedatectl says
    property string language: ""    // LANG of the system

    Process {
        id: looker
        running: true
        command: ["sh", "-c", 'timedatectl show; localectl status 2>/dev/null | sed -n "s/.*LANG=/LANG=/p"']
        stdout: StdioCollector {
            onStreamFinished: {
                const said = {};
                for (const line of text.split("\n"))
                    said[line.split("=")[0]] = line.slice(line.indexOf("=") + 1);
                page.clock = said;
                page.language = said.LANG ?? "";
            }
        }
    }
    Process {
        id: setter              // asks for the password, if that is necessary
        onExited: code => {
            looker.running = true;
            Daytime.find();         // the sun sets at another time there
            if (code !== 0)
                Indicator.say("error", "Nothing was changed");
        }
        function run(action: string, why: string, ...words): void {
            Auth.explain(why);
            command = [`${Paths.scripts}/as-admin.sh`, `org.freedesktop.${action}`, ...words];
            running = true;
        }
    }

    SettingsGroup {
        title: "CLOCK AND LANGUAGE"

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: "Time zone"
            }
            StyledText {
                text: (page.clock.Timezone ?? "").replace(/_/g, " ")
                color: Theme.overSurfaceVariant
            }
        }
        StyledTextField {
            id: zone
            Layout.fillWidth: true
            placeholderText: "Another one: type a city"
            onTextChanged: WorldClocks.listZones()
        }
        Flow {
            Layout.fillWidth: true
            visible: zone.text.length > 1
            spacing: Appearance.padding.small

            Repeater {
                model: zone.text.length < 2 ? [] : WorldClocks.zones.filter(z => z.toLowerCase().replace(/_/g, " ").includes(zone.text.toLowerCase())).slice(0, 8)

                TextButton {
                    required property string modelData
                    text: modelData.replace(/_/g, " ")
                    onClicked: {
                        setter.run("timedate1.set-timezone", "Aether changes the time zone.", "timedatectl", "set-timezone", modelData);
                        zone.clear();
                    }
                }
            }
        }
        OptionToggle {
            enabled: page.clock.CanNTP !== "no"
            label: "Set the clock from the internet"
            desc: page.clock.NTP === "yes" && page.clock.NTPSynchronized === "no" ? "It did not get an answer yet" : ""
            checked: page.clock.NTP === "yes"
            onToggled: v => setter.run("timedate1.set-ntp", v ? "Aether lets the laptop get the time from the internet." : "Aether no longer lets the laptop get the time from the internet.", "timedatectl", "set-ntp", v ? "true" : "false")
        }
        OptionToggle {
            label: "24 hours"
            checked: Config.bar.clock24h
            onToggled: v => Config.bar.clock24h = v
        }
        OptionSelect {
            label: "Language of the apps"
            desc: "Counts after the next login. For others, take the # away in /etc/locale.gen and run locale-gen"
            entries: locales.list.map(l => ({ name: locales.nameOf(l), value: l }))
            current: page.language
            shown: page.language ? locales.nameOf(page.language) : "Not set"
            onSelected: v => setter.run("locale1.set-locale", "Aether changes the language.", "localectl", "set-locale", `LANG=${v}`)

            Process {
                id: locales
                property list<string> list: []
                function nameOf(code: string): string {
                    const name = Qt.locale(code.split(".")[0]);
                    return /^C($|\.)/.test(code) ? "English, plain" : name.nativeLanguageName ? `${name.nativeLanguageName} (${name.nativeTerritoryName})` : code;
                }
                running: true
                command: ["localectl", "list-locales"]
                stdout: StdioCollector {
                    onStreamFinished: locales.list = text.split("\n").filter(l => l)
                }
            }
        }
    }

    SettingsGroup {
        title: "CALENDAR"

        OptionChoice {
            label: "The week starts on"
            options: ["1", "0", "6"]
            names: ({ "1": "Monday", "0": "Sunday", "6": "Saturday" })
            current: `${Config.agenda.weekStart}`
            onSelected: v => Config.agenda.weekStart = parseInt(v)
        }
        OptionToggle {
            label: "Numbers of the weeks"
            checked: Config.agenda.weekNumbers
            onToggled: v => Config.agenda.weekNumbers = v
        }
        OptionSlider {
            label: "Remind me of appointments"
            value: Config.agenda.remind
            from: 0; to: 60; stepSize: 5
            fmt: v => v > 0 ? `${Math.round(v)} min before` : "no"
            onMoved: v => Config.agenda.remind = Math.round(v)
        }
        Note {
            text: "Calendars from the web, such as a link from Google Calendar, Nextcloud or a page with holidays. Aether asks these addresses every few hours."
        }
        OptionList {
            label: "Calendars from the web"
            items: Config.agenda.links
            fields: [{ key: "name", placeholder: "Name", part: 0.25 }, { key: "url", placeholder: "https://…/calendar.ics", part: 0.75 }]
            onEdited: list => {
                Config.agenda.links = list;
                Agenda.load();
            }
        }
        Note {
            text: "Folders with calendars that other programs keep on this laptop, such as vdirsyncer."
        }
        OptionList {
            label: "Folders with calendars"
            items: Config.agenda.folders.map(f => ({ path: f }))
            fields: [{ key: "path", placeholder: "~/.calendars" }]
            onEdited: list => {
                Config.agenda.folders = list.map(f => f.path ?? "");
                Agenda.load();
            }
        }
    }

    SettingsGroup {
        title: "TIME ELSEWHERE"

        Repeater {
            model: Config.time.places

            RowLayout {
                required property string modelData
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: WorldClocks.cityOf(modelData)
                }
                StyledText {
                    text: modelData
                    color: Theme.overSurfaceVariant
                    font.pixelSize: Appearance.font.small
                }
                IconButton {
                    icon: "delete"
                    onClicked: Config.time.places = Config.time.places.filter(p => p !== modelData)
                }
            }
        }
        StyledTextField {
            id: city
            Layout.fillWidth: true
            placeholderText: "Find a city"
            onTextChanged: WorldClocks.listZones()
        }
        Flow {
            Layout.fillWidth: true
            visible: city.text.length > 1
            spacing: Appearance.padding.small

            Repeater {
                model: city.text.length < 2 ? [] : WorldClocks.zones.filter(z => z.toLowerCase().replace(/_/g, " ").includes(city.text.toLowerCase()) && !Config.time.places.includes(z)).slice(0, 8)

                TextButton {
                    required property string modelData
                    icon: "add"
                    text: modelData.replace(/_/g, " ")
                    onClicked: {
                        Config.time.places = [...Config.time.places, modelData];
                        city.clear();
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: "TIMERS AND ALARMS"

        OptionText {
            label: "Sound of alarms"
            placeholder: "alarm, message, done, a sound file, or empty for silence"
            value: Config.time.sound
            onEdited: v => Config.time.sound = v
        }
        Minutes {
            label: "Snooze"
            to: 30
            value: Config.time.snooze
            onMoved: v => Config.time.snooze = Math.round(v)
        }
        Minutes {
            label: "Pomodoro: work"
            from: 5; to: 90; stepSize: 5
            value: Config.time.work
            onMoved: v => Config.time.work = Math.round(v)
        }
        Minutes {
            label: "Pomodoro: rest"
            to: 30
            value: Config.time.rest
            onMoved: v => Config.time.rest = Math.round(v)
        }
        Minutes {
            label: "Pomodoro: long rest"
            from: 5; stepSize: 5
            value: Config.time.longRest
            onMoved: v => Config.time.longRest = Math.round(v)
        }
        OptionToggle {
            label: "No popups while you work in rounds"
            checked: Config.time.pomodoroQuiet
            onToggled: v => Config.time.pomodoroQuiet = v
        }
    }

    SettingsGroup {
        title: "YOU AND THE SCREEN"

        OptionSlider {
            label: "Tell me to look away"
            value: Config.time.breakEvery
            from: 0; to: 120; stepSize: 5
            fmt: v => v > 0 ? `every ${Math.round(v)} min` : "no"
            onMoved: v => Config.time.breakEvery = Math.round(v)
        }
        OptionToggle {
            label: "Screen time"
            desc: "Note how long you use which app, and show it in the dashboard. Stays on this laptop, for 60 days"
            checked: Config.time.screenTime
            onToggled: v => Config.time.screenTime = v
        }
    }

    SettingsGroup {
        title: "TO-DO AND NOTES"

        Note {
            text: "Plain text files. Any other app can read and change them, and you can sync them with whatever you like."
        }
        OptionText {
            label: "File for the to-do list"
            value: Config.todo.file
            onEdited: v => Config.todo.file = v || "~/.local/share/aether-data/todo.md"
        }
        OptionText {
            label: "Folder for the notes"
            folder: true
            value: Config.notes.folder
            onEdited: v => Config.notes.folder = v || "~/Documents/Notes"
        }
    }
}
