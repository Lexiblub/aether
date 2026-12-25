pragma Singleton
import Quickshell
import QtQuick

Singleton {
    readonly property string home: Quickshell.env("HOME")
    readonly property string config: `${Quickshell.env("XDG_CONFIG_HOME") || `${home}/.config`}/aether`
    readonly property string state: `${Quickshell.env("XDG_STATE_HOME") || `${home}/.local/state`}/aether`
    readonly property string cache: `${Quickshell.env("XDG_CACHE_HOME") || `${home}/.cache`}/aether`
    readonly property string data: Quickshell.shellDir   // where the shell itself is installed
    // Your calendar, to-do list and so on. Not next to the shell, where an update could delete them
    readonly property string files: `${Quickshell.env("XDG_DATA_HOME") || `${home}/.local/share`}/aether-data`
    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") || `/run/user/${Quickshell.env("UID")}`

    readonly property string scripts: `${data}/scripts`
    readonly property string themes: `${data}/themes`
    readonly property string schemeFile: `${state}/scheme.json`
    readonly property string wallpaperStateFile: `${state}/wallpaper`
    readonly property string firstStartFile: `${state}/first-start`     // from install.sh or bin/aether

    function expandHome(path: string): string {
        return path.startsWith("~") ? home + path.slice(1) : path;
    }

    function shortenHome(path: string): string {
        return path.startsWith(home) ? "~" + path.slice(home.length) : path;
    }

    /** The address of a file, whatever characters are in its name. Nothing if there is none. */
    function url(path: string): string {
        return path ? `file://${path.split("/").map(encodeURIComponent).join("/").replace(/'/g, "%27")}` : "";
    }

    /** The same for the folder of a FolderListModel, which decodes it twice. */
    function folderUrl(path: string): string {
        return url(path).replace(/%/g, "%25");
    }
}
