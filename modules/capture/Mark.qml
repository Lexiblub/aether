import QtQuick
import QtQuick.Shapes
import qs.config

/** One thing drawn on a picture: { kind, color, size, points | x y w h, text, n, dx, dy } */
Item {
    id: root

    required property var mark
    property Item picture: null         // for the kind that hides something

    readonly property string kind: mark.kind
    readonly property color ink: mark.color ?? "transparent"
    readonly property var p: mark.points ?? []

    x: mark.dx ?? 0
    y: mark.dy ?? 0
    visible: kind !== "crop"

    /** A soft line through all points. */
    function curve(points): string {
        if (points.length < 2)
            return points.length ? `M ${points[0].x} ${points[0].y} l 0.1 0.1` : "";
        let out = `M ${points[0].x} ${points[0].y}`;
        for (let i = 1; i < points.length - 1; i++)
            out += ` Q ${points[i].x} ${points[i].y} ${(points[i].x + points[i + 1].x) / 2} ${(points[i].y + points[i + 1].y) / 2}`;
        const end = points[points.length - 1];
        return `${out} L ${end.x} ${end.y}`;
    }

    // Lines of all kinds
    Loader {
        active: ["pen", "marker", "line", "arrow", "ellipse"].includes(root.kind)
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            opacity: root.kind === "marker" ? 0.45 : 1

            ShapePath {
                strokeColor: root.ink
                strokeWidth: (root.mark.size ?? 1) * (root.kind === "marker" ? 4 : 1)
                fillColor: "transparent"
                capStyle: root.kind === "marker" ? ShapePath.FlatCap : ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    path: {
                        const m = root.mark, s = root.p[0], e = root.p[root.p.length - 1];
                        if (root.kind !== "ellipse" && !s)
                            return "";
                        if (root.kind === "ellipse")
                            return `M ${m.x} ${m.y + m.h / 2} a ${m.w / 2} ${m.h / 2} 0 1 0 ${m.w} 0 a ${m.w / 2} ${m.h / 2} 0 1 0 ${-m.w} 0`;
                        if (root.kind === "arrow" || root.kind === "line") {
                            const a = Math.atan2(e.y - s.y, e.x - s.x), back = root.kind === "arrow" ? Math.min(m.size * 3.5, Math.hypot(e.x - s.x, e.y - s.y)) : 0;
                            return `M ${s.x} ${s.y} L ${e.x - Math.cos(a) * back} ${e.y - Math.sin(a) * back}`;
                        }
                        return root.curve(root.p);
                    }
                }
            }
            ShapePath {
                strokeColor: root.kind === "arrow" ? root.ink : "transparent"
                strokeWidth: root.kind === "arrow" ? 1 : -1
                fillColor: root.kind === "arrow" ? root.ink : "transparent"
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    path: {
                        const e = root.p[root.p.length - 1], s = root.p[0];
                        if (root.kind !== "arrow" || !e)
                            return "";
                        const a = Math.atan2(e.y - s.y, e.x - s.x), long = Math.min(root.mark.size * 4.5, Math.hypot(e.x - s.x, e.y - s.y)), wide = long * 0.5;
                        const bx = e.x - Math.cos(a) * long, by = e.y - Math.sin(a) * long;
                        return `M ${e.x} ${e.y} L ${bx - Math.sin(a) * wide} ${by + Math.cos(a) * wide} L ${bx + Math.sin(a) * wide} ${by - Math.cos(a) * wide} Z`;
                    }
                }
            }
        }
    }

    Rectangle {
        visible: root.kind === "box" || root.kind === "block"
        x: root.mark.x ?? 0
        y: root.mark.y ?? 0
        width: root.mark.w ?? 0
        height: root.mark.h ?? 0
        radius: root.kind === "box" ? root.mark.size : 0
        color: root.kind === "block" ? root.ink : "transparent"
        border.width: root.kind === "box" ? root.mark.size : 0
        border.color: root.ink
    }

    // Large squares instead of what was there
    Loader {
        active: root.kind === "hide" && root.picture !== null
        x: root.mark.x ?? 0
        y: root.mark.y ?? 0
        width: root.mark.w ?? 0
        height: root.mark.h ?? 0
        sourceComponent: ShaderEffectSource {
            readonly property real grain: Math.max(12, Math.min(root.picture.width, root.picture.height) / 60)
            sourceItem: root.picture
            sourceRect: Qt.rect(root.mark.x + root.x, root.mark.y + root.y, root.mark.w, root.mark.h)
            textureSize: Qt.size(Math.max(1, Math.round(root.mark.w / grain)), Math.max(1, Math.round(root.mark.h / grain)))
            smooth: false
        }
    }

    Rectangle {
        visible: root.kind === "number"
        readonly property real across: (root.mark.size ?? 1) * 9
        x: (root.mark.x ?? 0) - across / 2
        y: (root.mark.y ?? 0) - across / 2
        width: across
        height: across
        radius: across / 2
        color: root.ink

        Text {
            anchors.centerIn: parent
            text: root.mark.n ?? ""
            color: root.ink.hslLightness > 0.65 ? "black" : "white"
            font.family: Appearance.font.family
            font.pixelSize: Math.max(1, parent.across * 0.62)
            font.weight: 700
        }
    }

    Text {
        visible: root.kind === "text"
        x: root.mark.x ?? 0
        y: root.mark.y ?? 0
        text: root.mark.text ?? ""
        textFormat: Text.PlainText
        color: root.ink
        font.family: Appearance.font.family
        font.pixelSize: (root.mark.size ?? 1) * 7
        font.weight: 600
    }
}
