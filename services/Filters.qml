pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * Changes the colors of the whole screen: for color-blind eyes, in gray, inverted. One
 * small shader that Hyprland runs over the finished picture, and nothing at all while
 * everything is off.
 */
Singleton {
    id: root

    readonly property var blind: ({ "": "Off", protan: "Red looks weak", deutan: "Green looks weak", tritan: "Blue looks weak" })

    // Without hyprsunset, the night light is done here, too
    readonly property real warm: NightLight.installed ? 6500 : NightLight.kelvin
    readonly property real dim: NightLight.installed ? 1 : NightLight.dim
    readonly property var wanted: [Config.filters.gray, Config.filters.invert, Config.filters.blind, Config.filters.soft, warm, dim]
    readonly property bool active: Config.filters.gray > 0 || Config.filters.invert || Config.filters.blind !== "" || Config.filters.soft > 0 || warm < 6450 || dim < 1

    onWantedChanged: apply.restart()
    Component.onCompleted: {
        if (active)
            apply.start();
    }

    // What a color-blind eye cannot tell apart is moved into colors that it can: the part of
    // the picture that gets lost, from the model of Machado, Oliveira and Fernandes (2009),
    // is added to the other channels. Gray stays gray.
    readonly property var matrices: ({
        protan: "mat3(1.0000, 0.4789, 0.5973, 0.0000, 0.4769, -0.6887, 0.0000, 0.0442, 1.0914)",
        deutan: "mat3(1.0000, 0.1628, 0.4547, 0.0000, 0.7250, -0.6454, 0.0000, 0.1122, 1.1907)",
        tritan: "mat3(0.7412, 0.0751, 0.0000, -0.4072, 0.5852, 0.0000, 0.6660, 0.3397, 1.0000)"
    })

    /** White at this color temperature, as red, green and blue (Tanner Helland's curve). */
    function white(kelvin: real): list<real> {
        const t = kelvin / 100, fit = v => Math.max(0, Math.min(1, v / 255));
        return [1, fit(99.4708 * Math.log(t) - 161.1196), t <= 19 ? 0 : fit(138.5177 * Math.log(t - 10) - 305.0448)];
    }

    function source(): string {
        const f = v => v.toFixed(4);
        const lines = [];
        const c = Config.filters;
        if (matrices[c.blind])
            lines.push(`color.rgb = pow(clamp(${matrices[c.blind]} * pow(color.rgb, vec3(2.2)), 0.0, 1.0), vec3(1.0 / 2.2));`);
        if (c.gray > 0)
            lines.push(`color.rgb = mix(color.rgb, vec3(dot(color.rgb, vec3(0.2126, 0.7152, 0.0722))), ${f(c.gray)});`);
        if (c.invert)
            lines.push("color.rgb = 1.0 - color.rgb;");
        if (c.soft > 0)         // white is less bright, black stays black
            lines.push(`color.rgb = color.rgb / (1.0 + ${f(c.soft * 0.8)} * color.rgb);`);
        if (warm < 6450)
            lines.push(`color.rgb *= vec3(${white(warm).map(f).join(", ")});`);
        if (dim < 1)
            lines.push(`color.rgb *= ${f(dim)};`);
        return `#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;
void main() {
    vec4 color = texture(tex, v_texcoord);
    ${lines.join("\n    ")}
    fragColor = color;
}
`;
    }

    Timer {
        id: apply
        property bool odd: false
        interval: 60
        onTriggered: {
            if (!root.active)
                return Hypr.run('hl.config({ decoration = { screen_shader = "" } })', null);
            // Hyprland only reads it again if it has another name
            odd = !odd;
            const target = odd ? first : second;
            target.setText(root.source());
            Hypr.run(`hl.config({ decoration = { screen_shader = ${Hypr.lua(target.path)} } })`, null);
        }
    }

    Connections {
        target: Hyprland
        enabled: root.active
        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                apply.restart();
        }
    }

    FileView {
        id: first
        path: `${Paths.runtime}/aether-filter-1.frag`
        preload: false
        printErrors: false
        blockWrites: true
    }
    FileView {
        id: second
        path: `${Paths.runtime}/aether-filter-2.frag`
        preload: false
        printErrors: false
        blockWrites: true
    }
}
