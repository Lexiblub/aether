import QtQuick
import QtQuick.Shapes
import "../utils/Qr.js" as Qr

/** A QR code. Always dark on white with a quiet border, or phones do not read it. */
Rectangle {
    id: root

    property string text: ""
    readonly property var rows: text ? Qr.encode(text) ?? [] : []        // too long: null
    readonly property real dot: width / (rows.length + 8)

    implicitWidth: 220
    implicitHeight: width
    radius: 8
    color: "white"

    // One path for the whole code: each run of dark dots in a row is a rectangle
    readonly property string path: {
        let out = "";
        rows.forEach((row, y) => {
            for (let x = 0; x < row.length; x++) {
                if (!row[x])
                    continue;
                let end = x;
                while (row[end + 1])
                    end++;
                out += `M${x} ${y}h${end - x + 1}v1h-${end - x + 1}z`;
                x = end;
            }
        });
        return out;
    }

    Shape {
        x: root.dot * 4
        y: root.dot * 4
        antialiasing: false
        transform: Scale {
            xScale: root.dot
            yScale: root.dot
        }

        ShapePath {
            strokeWidth: -1
            fillColor: "black"
            PathSvg {
                path: root.path
            }
        }
    }
}
