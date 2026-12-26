import QtQuick
import qs.config
import qs.modules.bar
import qs.services

BarButton {
    id: root

    readonly property real load: SystemStats.cpu
    readonly property bool awake: load > 0.08 && !(Battery.present && !Battery.pluggedIn && Battery.percentage < 0.2)
    property int step: 0

    // Drawn here, so that it has the color of the theme
    readonly property var pictures: [
        ["....................", "....................", "....................", "......########......", "....############.#.#", "...#############.###", "..##################", "..##################", "..#################.", "..################.."],
        ["................#.#.", ".#..............###.", "#..............#####", "#....##############.", ".#################..", "..###############...", "..##############....", ".###.......#####....", "##.............###..", "#................##."],
        ["....................", "................#.#.", "##..............###.", "..#...##############", "...###############..", "....#############...", "....############....", "...###......####....", "....##........##....", ".....#.........#...."],
        ["....................", "................#.#.", "................###.", "###...#############.", "...###############..", "....#############...", ".....###########....", ".....###.....##.....", ".....##.#...##......", "......#..#.#........"],
        ["................#.#.", "................###.", ".#.............#####", "#.#..#############..", "...##############...", "...#############....", "....##########......", "....##.##..###......", ".....#..##..##......", "..........#...#....."]
    ].map(rows => rows.reduce((path, row, y) => {
        for (let x = row.indexOf("#"); x >= 0; x = row.indexOf("#", x)) {
            let end = x;
            while (row[end] === "#")
                end++;
            path += `M${x} ${y}h${end - x}v1h${x - end}z`;
            x = end;
        }
        return path;
    }, ""))

    hint: `The processor works at ${Math.round(load * 100)}%`
    implicitWidth: 40
    implicitHeight: 26
    onClicked: Visibilities.toggle("tasks", "")

    Component.onCompleted: SystemStats.watchers++
    Component.onDestruction: SystemStats.watchers--

    Repeater {
        model: root.pictures.length
        Image {
            required property int index
            anchors.centerIn: parent
            visible: index === (root.awake ? 1 + root.step : 0)
            width: 30
            height: 15
            sourceSize: Qt.size(60, 30)
            source: `data:image/svg+xml;utf8,<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 10" shape-rendering="crispEdges"><path fill="rgb(${[Theme.overSurface.r, Theme.overSurface.g, Theme.overSurface.b].map(c => Math.round(c * 255)).join(",")})" d="${root.pictures[index]}"/></svg>`
        }
    }
    Timer {
        running: root.awake && !Visibilities.locked && !Windows.fullscreen
        repeat: true
        interval: Math.max(55, 230 - 190 * Math.sqrt(root.load))
        onTriggered: root.step = (root.step + 1) % 4
    }
}
