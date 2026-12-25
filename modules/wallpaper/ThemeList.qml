import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Every theme as a small picture of itself, and the ways to make one. */
Flickable {
    id: root

    property string words: ""
    readonly property int perRow: Math.max(2, Math.floor((width - 12) / 180))
    readonly property real cardWidth: Math.floor((width - 12 - (perRow - 1) * Appearance.padding.normal) / perRow)

    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}

    ColumnLayout {
        id: column
        width: root.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            visible: root.words === ""
            spacing: Appearance.padding.small

            TextButton {
                icon: "wallpaper"
                text: "From the wallpaper"
                kind: Schemes.current === "dynamic" ? "filled" : "tonal"
                onClicked: Schemes.set("dynamic")
            }
            StyledText {
                leftPadding: Appearance.padding.normal
                text: "or from a color:"
                color: Theme.overSurfaceVariant
            }
            Repeater {
                model: ["#e5484d", "#f76b15", "#e2a336", "#46a758", "#12a594", "#0090ff", "#6e56cf", "#d6409f"]
                Rectangle {
                    id: dot
                    required property string modelData
                    readonly property bool active: Schemes.current === "color" && Config.appearance.color === modelData
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 13
                    color: modelData
                    border.width: active ? 3 : 0
                    border.color: Theme.overSurface
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Config.appearance.color = dot.modelData;
                            Schemes.set("color");
                        }
                    }
                }
            }
            StyledTextField {
                Layout.preferredWidth: 100
                text: Config.appearance.color
                font.family: Appearance.font.mono
                font.pixelSize: Appearance.font.small
                onAccepted: {
                    if (!/^#?[0-9a-fA-F]{6}$/.test(text))
                        return;
                    Config.appearance.color = `#${text.replace("#", "")}`;
                    Schemes.set("color");
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: Schemes.made && root.words === ""
            spacing: Appearance.padding.small
            Repeater {
                model: Object.keys(Schemes.styles)
                TextButton {
                    required property string modelData
                    implicitHeight: 30
                    kind: Config.appearance.style === modelData ? "tonal" : "plain"
                    text: Schemes.styles[modelData]
                    onClicked: {
                        Config.appearance.style = modelData;
                        Schemes.generate();
                    }
                }
            }
        }

        Repeater {
            model: [{ name: "Dark", flavor: "dark" }, { name: "Light", flavor: "light" }]

            ColumnLayout {
                id: half
                required property var modelData
                readonly property var themes: Schemes.all.filter(t => (t.flavor === "light") === (modelData.flavor === "light") && t.label.toLowerCase().includes(root.words.toLowerCase()))

                Layout.fillWidth: true
                visible: themes.length > 0
                spacing: Appearance.padding.small

                StyledText {
                    text: half.modelData.name
                    font.weight: 600
                    color: Theme.primary
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: Appearance.padding.normal

                    Repeater {
                        model: half.themes

                        Rectangle {
                            id: card
                            required property var modelData
                            readonly property var t: modelData
                            readonly property bool active: Schemes.current === t.name

                            width: root.cardWidth
                            height: 92
                            radius: Appearance.rounding.normal
                            color: t.surface
                            border.width: active ? 3 : 1
                            border.color: active ? Theme.primary : Theme.outlineVariant

                            // A bar, a card and some text, as in the shell
                            Rectangle {
                                x: 8
                                y: 8
                                width: 12
                                height: parent.height - 16
                                radius: 6
                                color: card.t.surfaceContainerHigh
                                Rectangle {
                                    x: 3
                                    y: 5
                                    width: 6
                                    height: 16
                                    radius: 3
                                    color: card.t.primary
                                }
                            }
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 30
                                anchors.topMargin: 10
                                anchors.rightMargin: 8
                                anchors.bottomMargin: 10
                                spacing: 5

                                StyledText {
                                    Layout.fillWidth: true
                                    text: card.t.label
                                    font.weight: 600
                                    font.pixelSize: Appearance.font.small
                                    color: card.t.onSurface
                                }
                                Row {
                                    spacing: 5
                                    Repeater {
                                        model: ["primary", "secondary", "tertiary", "error"]
                                        Rectangle {
                                            required property string modelData
                                            width: 18
                                            height: 18
                                            radius: 9
                                            color: card.t[modelData]
                                        }
                                    }
                                }
                                Row {
                                    spacing: 0
                                    visible: !!card.t.terminal
                                    Repeater {
                                        model: (card.t.terminal ?? []).slice(1, 7)
                                        Rectangle {
                                            required property string modelData
                                            width: 20
                                            height: 6
                                            color: modelData
                                        }
                                    }
                                }
                            }
                            StateLayer {
                                onClicked: Schemes.set(card.t.name)
                            }
                        }
                    }
                }
            }
        }
    }
}
