pragma Singleton
import Quickshell
import QtQuick

/** Ready-made styles for how windows move. "" leaves it to your own Hyprland config. */
Singleton {
    id: root

    readonly property list<var> all: [
        { id: "", name: "Your own config" },
        { id: "smooth", name: "Smooth" },
        { id: "fast", name: "Fast" },
        { id: "bouncy", name: "Bouncy" },
        { id: "slide", name: "Slide" },
        { id: "calm", name: "Calm" },
        { id: "off", name: "None" }
    ]

    readonly property var curves: ({
        emphasized: [[0.05, 0.7], [0.1, 1]], quick: [[0.2, 0], [0, 1]], overshot: [[0.05, 0.9], [0.1, 1.08]], gentle: [[0.4, 0], [0.2, 1]], linear: [[0, 0], [1, 1]]
    })

    // leaf: [speed (in tenths of a second), curve, style]
    readonly property var styles: ({
        smooth: { windowsIn: [5, "emphasized", "popin 80%"], windowsOut: [3, "gentle", "popin 80%"], windowsMove: [5, "emphasized"], border: [6, "gentle"], fade: [3, "gentle"],
            layersIn: [4, "emphasized", "slide"], layersOut: [2, "gentle", "slide"], workspaces: [5, "emphasized", "slide"], specialWorkspace: [4, "emphasized", "slidevert"] },
        fast: { windowsIn: [2, "quick", "popin 90%"], windowsOut: [1.5, "quick", "popin 90%"], windowsMove: [2, "quick"], border: [2, "linear"], fade: [1.5, "linear"],
            layersIn: [1.5, "quick", "fade"], layersOut: [1, "quick", "fade"], workspaces: [2, "quick", "slide"], specialWorkspace: [2, "quick", "slidevert"] },
        bouncy: { windowsIn: [6, "overshot", "popin 60%"], windowsOut: [4, "gentle", "popin 60%"], windowsMove: [6, "overshot"], border: [6, "gentle"], fade: [4, "gentle"],
            layersIn: [5, "overshot", "slide"], layersOut: [3, "gentle", "slide"], workspaces: [6, "overshot", "slide"], specialWorkspace: [6, "overshot", "slidevert"] },
        slide: { windowsIn: [5, "emphasized", "slide"], windowsOut: [4, "gentle", "slide"], windowsMove: [5, "emphasized"], border: [5, "gentle"], fade: [3, "gentle"],
            layersIn: [4, "emphasized", "slide"], layersOut: [2, "gentle", "slide"], workspaces: [5, "emphasized", "slidevert"], specialWorkspace: [4, "emphasized", "slidevert"] },
        calm: { windowsIn: [6, "gentle", "popin 95%"], windowsOut: [4, "gentle", "popin 95%"], windowsMove: [6, "gentle"], border: [8, "gentle"], fade: [6, "gentle"],
            layersIn: [4, "gentle", "fade"], layersOut: [3, "gentle", "fade"], workspaces: [6, "gentle", "fade"], specialWorkspace: [5, "gentle", "fade"] }
    })

    /** The arguments for pcall, one line for each thing to set. */
    function lua(id: string): list<string> {
        if (id === "off")
            return ["hl.config, { animations = { enabled = false } }"];
        const style = styles[id];
        if (!style)
            return [];
        const used = [...new Set(Object.values(style).map(s => s[1]))];
        return [
            "hl.config, { animations = { enabled = true } }",
            ...used.map(c => `hl.curve, "aether-${c}", { type = "bezier", points = { { ${curves[c][0].join(", ")} }, { ${curves[c][1].join(", ")} } } }`),
            ...Object.keys(style).map(leaf => {
                const [speed, curve, look] = [...style[leaf], ""];
                return `hl.animation, { leaf = "${leaf}", enabled = true, speed = ${speed}, bezier = "aether-${curve}"${look ? `, style = "${look}"` : ""} }`;
            })
        ];
    }
}
