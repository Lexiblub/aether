import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.utils
import qs.widgets

/** One line of the launcher. It shows one result after the other while you type. */
StyledRect {
    id: row

    required property var result
    property bool sel: false
    property bool hasMore: false

    signal chosen()
    signal more()

    readonly property color ink: sel ? Theme.overPrimaryContainer : Theme.overSurface
    readonly property color faint: sel ? Theme.overPrimaryContainer : Theme.overSurfaceVariant

    radius: Appearance.rounding.normal
    color: sel ? Theme.primaryContainer : "transparent"

    StateLayer {
        layerColor: row.ink
        onClicked: row.chosen()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Appearance.padding.normal
        anchors.rightMargin: Appearance.padding.small
        spacing: Appearance.padding.normal

        // Only the kind of picture that this result has gets created
        Loader {
            Layout.preferredWidth: item && item.implicitWidth > 32 ? Math.min(item.implicitWidth, 120) : 32
            sourceComponent: row.result.app ? appIcon : row.result.glyph ? glyph : row.result.swatch ? swatch
                : row.result.picture || row.result.image ? picture : symbol
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: row.result.name
                font.pixelSize: row.result.big ? Appearance.font.larger : Appearance.font.normal
                font.weight: row.result.big ? 600 : 400
                color: row.ink
                maximumLineCount: 1
            }

            StyledText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: [row.result.now?.(), row.result.desc].filter(t => t).join("  ·  ")
                font.pixelSize: Appearance.font.small
                color: row.faint
                opacity: 0.8
                maximumLineCount: 1
            }
        }

        IconButton {
            visible: row.hasMore && row.sel
            icon: "chevron_right"
            iconSize: Appearance.font.large
            iconColor: row.ink
            onClicked: row.more()
        }
    }

    Component {
        id: appIcon
        AppIcon {
            size: 30
            name: row.result.app
        }
    }

    Component {
        id: symbol
        MaterialIcon {
            text: row.result.symbol ?? "chevron_right"
            color: row.faint
        }
    }

    Component {
        id: glyph
        StyledText {
            text: row.result.glyph
            // Text faces are long, emoji are not
            font.pixelSize: text.length > 4 ? Appearance.font.normal : 24
            horizontalAlignment: Text.AlignHCenter
            color: row.ink
        }
    }

    Component {
        id: swatch
        Rectangle {
            implicitWidth: 30
            implicitHeight: 30
            radius: Appearance.rounding.small
            color: row.result.swatch
            border.width: 1
            border.color: Theme.outlineVariant
        }
    }

    Component {
        id: picture
        ClippingRectangle {
            id: frame
            implicitWidth: row.result.image ? 64 : 34
            implicitHeight: 34
            radius: Appearance.rounding.small
            color: Theme.raised(Theme.surfaceContainerHighest, Theme.surfaceContainer)

            // An old copy has to be fetched from the history first
            readonly property int copy: row.result.image ?? 0
            property string fetched: ""
            onCopyChanged: fetch()
            Component.onCompleted: fetch()

            function fetch(): void {
                fetched = "";
                if (copy > 0)
                    fetcher.exec(["sh", "-c", 'umask 077; [ -s "$2" ] || cliphist decode "$1" > "$2"', "sh", String(copy), `${Paths.runtime}/aether-clip-${copy}`]);
            }

            Process {
                id: fetcher
                onExited: code => {
                    if (code === 0)
                        frame.fetched = `file://${Paths.runtime}/aether-clip-${frame.copy}`;
                }
            }

            Image {
                anchors.fill: parent
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop
                sourceSize.height: 80
                source: row.result.picture ? Paths.url(row.result.picture) : frame.fetched
            }
        }
    }
}
