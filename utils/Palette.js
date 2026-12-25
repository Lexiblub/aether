.pragma library

// Colors for terminals and editors that go with a theme: a theme has roles, such as
// "primary", and those programs want a red, a green, a blue...

function rgb(hex) {
    return [1, 3, 5].map(i => parseInt(hex.substr(i, 2), 16) / 255);
}

function hex(r, g, b) {
    return "#" + [r, g, b].map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join("");
}

/** [hue 0..360, saturation 0..1, lightness 0..1] */
function hsl(color) {
    const [r, g, b] = rgb(color);
    const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min, l = (max + min) / 2;
    if (d === 0)
        return [0, 0, l];
    const h = max === r ? ((g - b) / d + 6) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
    return [h * 60, d / (1 - Math.abs(2 * l - 1)), l];
}

function fromHsl(h, s, l) {
    const c = (1 - Math.abs(2 * l - 1)) * s, x = c * (1 - Math.abs((h / 60) % 2 - 1)), m = l - c / 2;
    const [r, g, b] = h < 60 ? [c, x, 0] : h < 120 ? [x, c, 0] : h < 180 ? [0, c, x] : h < 240 ? [0, x, c] : h < 300 ? [x, 0, c] : [c, 0, x];
    return hex(r + m, g + m, b + m);
}

function luminance(color) {
    const [r, g, b] = rgb(color).map(v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

function contrast(a, b) {
    const x = luminance(a), y = luminance(b);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

/** Makes a color lighter or darker until it can be read on this background. */
function readable(color, back, least) {
    let [h, s, l] = hsl(color);
    const step = luminance(back) < 0.3 ? 0.02 : -0.02;
    for (let i = 0; i < 40 && contrast(fromHsl(h, s, l), back) < least; i++)
        l = Math.max(0, Math.min(1, l + step));
    return fromHsl(h, s, l);
}

/** The 16 colors of a terminal, a little shifted towards the main color of the theme. */
function terminal(theme, dark) {
    const [mainHue, mainSaturation] = hsl(theme.primary);
    const colorful = Math.min(0.75, 0.35 + mainSaturation * 0.4);
    const make = (hue, bright) => {
        let away = ((mainHue - hue + 540) % 360) - 180;
        const shifted = mainSaturation < 0.05 ? hue : (hue + Math.sign(away) * Math.min(12, Math.abs(away) * 0.3) + 360) % 360;
        return readable(fromHsl(shifted, colorful, dark ? (bright ? 0.76 : 0.68) : (bright ? 0.36 : 0.42)), theme.surface, 4.5);
    };
    const hues = [4, 125, 42, 215, 290, 180];
    const grays = dark ? [theme.surfaceContainerHighest, theme.onSurfaceVariant, theme.outline, theme.onSurface] : [theme.onSurface, theme.outlineVariant, theme.onSurfaceVariant, theme.surfaceContainerHighest];
    return [grays[0], ...hues.map(h => make(h, false)), grays[1], grays[2], ...hues.map(h => make(h, true)), grays[3]];
}
