import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

/** How long you used which app: one day, and the week around it. */
RowLayout {
    id: root

    property int back: 0        // days ago

    readonly property string key: ScreenTime.dayOf(Date.now() - back * 864e5)
    readonly property var apps: {
        const day = ScreenTime.days[key] ?? {};
        return Object.keys(day).map(id => ({ id, seconds: day[id] })).sort((a, b) => b.seconds - a.seconds).slice(0, 12);
    }
    readonly property var week: [6, 5, 4, 3, 2, 1, 0].map(ago => {
        const day = ScreenTime.days[ScreenTime.dayOf(Date.now() - ago * 864e5)] ?? {};
        return { ago, seconds: Object.values(day).reduce((a, b) => a + b, 0) };
    })
    readonly property real most: Math.max(1, ...apps.map(a => a.seconds))
    readonly property real longest: Math.max(1, ...week.map(d => d.seconds))

    spacing: Appearance.padding.large

    Component.onCompleted: ScreenTime.flush()

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Appearance.padding.small

        StyledText {
            text: `${root.back === 0 ? "Today" : Qt.formatDate(new Date(Date.now() - root.back * 864e5), "dddd")}: ${When.duration(Math.round(root.week.find(d => d.ago === root.back).seconds / 60) * 60000)}`
            font.weight: 600
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: rows.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: rows
                width: parent.width
                spacing: Appearance.padding.small

                Repeater {
                    model: root.apps

                    RowLayout {
                        id: app
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Appearance.padding.normal

                        AppIcon {
                            name: Windows.icon(app.modelData.id)
                            size: 24
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            RowLayout {
                                StyledText {
                                    Layout.fillWidth: true
                                    text: Windows.app(app.modelData.id)?.name ?? app.modelData.id
                                    font.pixelSize: Appearance.font.small
                                }
                                StyledText {
                                    text: When.duration(Math.max(60, Math.round(app.modelData.seconds / 60) * 60) * 1000)
                                    font.pixelSize: Appearance.font.small
                                    color: Theme.overSurfaceVariant
                                }
                            }
                            Rectangle {
                                implicitWidth: Math.max(4, parent.width * app.modelData.seconds / root.most)
                                implicitHeight: 6
                                radius: 3
                                color: Theme.primary
                            }
                        }
                    }
                }

                StyledText {
                    visible: root.apps.length === 0
                    text: "Nothing noted on this day"
                    color: Theme.overSurfaceVariant
                }
            }
        }
    }

    StyledRect {
        Layout.preferredWidth: 300
        Layout.maximumWidth: 300
        Layout.fillHeight: true
        radius: Appearance.rounding.large
        color: Theme.raised(Theme.surfaceContainer)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Appearance.padding.large

            StyledText {
                text: "This week"
                font.weight: 600
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6

                Repeater {
                    model: root.week

                    Item {
                        id: day
                        required property var modelData
                        readonly property bool chosen: root.back === modelData.ago

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            id: bar
                            anchors.bottom: name.top
                            anchors.bottomMargin: 4
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(22, parent.width - 4)
                            height: Math.max(3, (parent.height - 44) * day.modelData.seconds / root.longest)
                            radius: 4
                            color: day.chosen ? Theme.primary : Theme.alpha(Theme.primary, 0.4)
                        }
                        StyledText {
                            anchors.bottom: bar.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: day.chosen || over.hovered
                            text: `${(day.modelData.seconds / 3600).toFixed(1)} h`
                            font.pixelSize: Appearance.font.small
                        }
                        StyledText {
                            id: name
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Qt.formatDate(new Date(Date.now() - day.modelData.ago * 864e5), "ddd")
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                        HoverHandler {
                            id: over
                        }
                        TapHandler {
                            onTapped: root.back = day.modelData.ago
                        }
                    }
                }
            }
            TextButton {
                kind: "danger"
                icon: "delete_sweep"
                text: "Forget all of it"
                onClicked: ScreenTime.forget()
            }
        }
    }
}
