pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Exchange rates for the calculator. Only fetched if you turned currencies on, once a day. */
Singleton {
    id: root

    property var rates: null    // how much of each you get for a euro: { EUR: 1, USD: 1.08... }
    readonly property bool wanted: Config.launcher.currency

    onWantedChanged: wanted ? refresh() : rates = null

    function refresh(): void {
        if (wanted && !fetch.running)
            fetch.running = true;
    }

    FileView {
        id: saved
        path: root.wanted ? `${Paths.cache}/rates.json` : ""
        printErrors: false
        onLoaded: {
            try {
                const answer = JSON.parse(text());
                root.rates = Object.assign({ EUR: 1 }, answer.rates);
                if (Date.now() - new Date(`${answer.date}T16:00:00Z`) > 864e5)
                    root.refresh();
            } catch (e) {
                root.refresh();
            }
        }
        onLoadFailed: root.refresh()
    }

    Process {
        id: fetch
        command: ["sh", "-c", 'mkdir -p "$1" && curl -sfL --max-time 10 "https://api.frankfurter.dev/v1/latest?base=EUR" -o "$1/rates.new" && mv "$1/rates.new" "$1/rates.json"',
            "sh", Paths.cache]
        onExited: code => {
            if (code === 0)
                again.restart();
        }
    }

    Timer {
        id: again
        interval: 50
        property bool once: false
        onTriggered: {
            if (once)
                return;     // the bank does not publish on weekends: do not ask again and again
            once = true;
            saved.reload();
        }
    }
}
