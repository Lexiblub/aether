pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import qs.config
import qs.utils

Singleton {
    id: root

    property bool dnd: false            // you asked for silence
    property real dndUntil: 0           // when it ends by itself, 0 = never
    property list<var> popups: []       // notifications currently shown as popups
    readonly property var all: server.trackedNotifications
    readonly property int count: all.values.length

    // Gone ones, as plain data: { app, icon, summary, body, at }. Only in memory.
    property list<var> past: []

    readonly property bool quiet: dnd || nightly || Config.notifs.quietWhileSharing && Privacy.screen
        || Config.notifs.quietInFullscreen && Windows.fullscreen

    // ----- do not disturb -----

    onQuietChanged: {
        if (quiet)
            popups = popups.filter(n => n.urgency === NotificationUrgency.Critical);
    }

    onDndChanged: {
        if (!dnd)
            dndUntil = 0;
    }

    function toggleDnd(): void {
        dnd = !dnd;
    }

    /** Silence for a while, in minutes. */
    function quietFor(minutes: int): void {
        dnd = true;
        dndUntil = Date.now() + minutes * 60000;
    }

    Timer {
        interval: Math.max(1000, root.dndUntil - Date.now())
        running: root.dndUntil > 0
        onTriggered: root.dnd = false
    }

    // Quiet hours. One timer, set to when they begin or end.
    property bool nightly: false

    function minutesOf(time: string): int {
        const [h, m] = time.split(":");
        return (+h || 0) * 60 + (+m || 0);
    }

    readonly property string hours: Config.notifs.quietHours ? `${Config.notifs.quietFrom}-${Config.notifs.quietTo}` : ""
    onHoursChanged: lookAtHours()

    function lookAtHours(): void {
        if (!hours) {
            nightly = false;
            return;
        }
        const from = minutesOf(Config.notifs.quietFrom), to = minutesOf(Config.notifs.quietTo);
        const d = new Date();
        const now = d.getHours() * 60 + d.getMinutes();
        nightly = from <= to ? now >= from && now < to : now >= from || now < to;
        const change = ((nightly ? to : from) - now + 1440) % 1440 || 1440;
        hoursTimer.interval = Math.min(change * 60000 - d.getSeconds() * 1000 + 500, 1800000);
        hoursTimer.restart();
    }

    Timer {
        id: hoursTimer
        onTriggered: root.lookAtHours()
    }

    // ----- what is in a notification -----

    /**
     * What a notification says, for Text.StyledText. Apps may use a little formatting.
     * Other tags show as they are; <img> would load a picture from the web.
     */
    function body(n): string {
        return (n?.body ?? "").replace(/&(?!(amp|lt|gt|quot|apos|nbsp|#\d+|#x[\da-f]+);)/gi, "&amp;").replace(/<(?!\/?(b|i|u|a|br)\b)/gi, "&lt;").replace(/\n/g, "<br>");
    }

    /** The code to type in somewhere, if this is a message with one. */
    function code(n): string {
        const text = `${n?.summary ?? ""} ${n?.body ?? ""}`.replace(/<[^>]*>/g, " ");
        if (!/\b(code|otp|pin|tan|verif|passcode|one-time|einmal|bestätig|sicherheits)/i.test(text))
            return "";
        const m = text.match(/(?:^|[^\d.,:\/-])((?:[A-Z]{1,3}-)?\d{3}[ -]?\d{3}|\d{4,8})(?![\d.,:\/-]*\d)/);
        return m ? m[1].replace(/^[A-Z]+-|[ -]/g, "") : "";
    }

    function appOf(n): string {
        return n?.appName || n?.desktopEntry || "App";
    }

    function iconOf(n): string {
        return Icons.app(n?.appIcon) || Icons.app(Windows.icon(n?.desktopEntry || n?.appName || ""));
    }

    /** 0 to 1 if it shows how far something is, otherwise -1. */
    function progress(n): real {
        const value = n?.hints.value;
        return value === undefined ? -1 : Math.max(0, Math.min(1, value / 100));
    }

    /** How many notifications an app has here. */
    function countFor(appId: string, name: string): int {
        return all.values.filter(n => n.desktopEntry === appId || name && n.appName === name).length;
    }

    // Newest first, and with the option for it, one entry for each app: { app, list }
    readonly property var groups: {
        const list = [...all.values].reverse();
        if (!Config.notifs.group)
            return list.map(n => ({ key: `${n.id}`, app: appOf(n), list: [n] }));
        const groups = {};
        for (const n of list) {
            const app = appOf(n);
            (groups[app] = groups[app] ?? { key: app, app, list: [] }).list.push(n);
        }
        return Object.values(groups);
    }

    // ----- what can be done with one -----

    function removePopup(n): void {
        popups = popups.filter(p => p !== n);
    }

    function dismissById(id: int): void {
        all.values.find(n => n.id === id)?.dismiss();
    }

    function clear(list): void {
        for (const n of [...list])
            n.dismiss();
    }

    function clearAll(): void {
        clear(all.values);
        popups = [];
        past = [];
    }

    /** The button that the app meant for a click, or its window. */
    function open(n): void {
        const action = n.actions.find(a => a.identifier === "default");
        if (action) {
            action.invoke();
            if (!n.resident)
                n.dismiss();
            return;
        }
        const id = (n.desktopEntry || n.appName).toLowerCase();
        Windows.refresh(() => {
            const window = Windows.clients.find(c => id && (c.app.toLowerCase() === id || Windows.app(c.app)?.id.toLowerCase() === id));
            if (window)
                Windows.focus(window.address);
        });
        removePopup(n);
    }

    function setRule(app: string, changes): void {
        const rule = Object.assign({ app }, Config.notifs.rules.find(r => r.app === app), changes);
        const plain = !rule.show && rule.sound !== false;
        Config.notifs.rules = [...Config.notifs.rules.filter(r => r.app !== app), ...(plain ? [] : [rule])];
    }

    function ruleFor(n): var {
        return Config.notifs.rules.find(r => r.app === appOf(n) || r.app && r.app === n.desktopEntry) ?? {};
    }

    property bool flashing: false

    // ----- receive them -----

    NotificationServer {
        id: server

        keepOnReload: false
        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        inlineReplySupported: true
        persistenceSupported: true

        onNotification: n => {
            const rule = root.ruleFor(n);
            if (rule.show === "never")
                return;         // not tracked, so it is gone at once
            const critical = n.urgency === NotificationUrgency.Critical;

            // Something that counts up replaces its older self, such as the volume of other tools
            const tag = n.hints["x-canonical-private-synchronous"] || n.hints["x-dunst-stack-tag"];
            if (tag) {
                for (const old of [...root.all.values]) {
                    if (old !== n && (old.hints["x-canonical-private-synchronous"] || old.hints["x-dunst-stack-tag"]) === tag)
                        old.dismiss();
                }
            }

            n.tracked = true;
            const at = Date.now();
            const copy = { app: root.appOf(n), icon: root.iconOf(n), summary: n.summary, body: root.body(n), at };
            n.closed.connect(() => root.remember(copy));

            // Critical ones, such as an empty battery, always show
            if (!critical && (root.quiet || rule.show === "quiet"))
                return;
            root.popups = [...root.popups, n].slice(-Config.notifs.maxVisible);
            if (Config.notifs.flash)
                root.flashing = true;
            if (Config.notifs.sound && rule.sound !== false && !n.hints["suppress-sound"])
                Quickshell.execDetached([`${Paths.scripts}/sound.sh`, Config.notifs.sound === "default" ? "message" : Config.notifs.sound]);
        }
    }

    function remember(copy): void {
        if (Config.notifs.past > 0 && copy.summary)
            past = [copy, ...past].slice(0, Config.notifs.past);
    }

    // Drop popups whose notification got dismissed elsewhere
    Connections {
        target: server.trackedNotifications

        function onValuesChanged(): void {
            const left = root.popups.filter(p => server.trackedNotifications.values.includes(p));
            if (left.length !== root.popups.length)
                root.popups = left;
        }
    }
}
