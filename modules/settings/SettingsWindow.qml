import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

LazyLoader {
    active: Visibilities.settings

    FloatingWindow {
        id: win

        title: "Aether Settings"
        implicitWidth: 1100
        implicitHeight: 720
        color: Theme.surface
        visible: true
        onVisibleChanged: {
            if (!visible)
                Visibilities.settings = false;
        }

        property int page: 0
        readonly property list<var> pages: [
            { icon: "palette", label: "Appearance" },
            { icon: "space_dashboard", label: "Bar" },
            { icon: "tune", label: "Modules" },
            { icon: "battery_android_bolt", label: "Power" },
            { icon: "smart_toy", label: "AI" },
            { icon: "partly_cloudy_day", label: "Weather" },
            { icon: "shield", label: "Security" },
            { icon: "info", label: "About" }
        ]

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // ----- nav sidebar -----
            Rectangle {
                Layout.fillHeight: true
                implicitWidth: 240
                color: Theme.surfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.padding.large
                    spacing: Appearance.padding.small

                    RowLayout {
                        Layout.bottomMargin: Appearance.padding.large
                        spacing: Appearance.padding.normal

                        MaterialIcon {
                            text: "asterisk"
                            color: Theme.primary
                        }
                        StyledText {
                            text: "Aether"
                            font.pixelSize: Appearance.font.larger
                            font.weight: 700
                        }
                    }

                    Repeater {
                        model: win.pages

                        StyledRect {
                            id: navItem

                            required property var modelData
                            required property int index
                            readonly property bool active: win.page === index

                            Layout.fillWidth: true
                            implicitHeight: 44
                            radius: Appearance.rounding.full
                            color: active ? Theme.primaryContainer : "transparent"

                            StateLayer {
                                onClicked: win.page = navItem.index
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Appearance.padding.large
                                spacing: Appearance.padding.normal

                                MaterialIcon {
                                    text: navItem.modelData.icon
                                    fill: navItem.active ? 1 : 0
                                    font.pixelSize: Appearance.font.large
                                    color: navItem.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: navItem.modelData.label
                                    font.weight: navItem.active ? 600 : 400
                                    color: navItem.active ? Theme.overPrimaryContainer : Theme.overSurface
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    StyledText {
                        text: "Changes apply instantly"
                        font.pixelSize: Appearance.font.small
                        color: Theme.outline
                    }
                }
            }

            // ----- page area -----
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: pageLoader.implicitHeight + Appearance.padding.larger * 2
                clip: true

                ColumnLayout {
                    id: pageLoader
                    x: Appearance.padding.larger
                    y: Appearance.padding.larger
                    width: parent.width - Appearance.padding.larger * 2

                    AppearancePage { visible: win.page === 0 }
                    BarPage { visible: win.page === 1 }
                    ModulesPage { visible: win.page === 2 }
                    PowerPage { visible: win.page === 3 }
                    AiPage { visible: win.page === 4 }
                    WeatherPage { visible: win.page === 5 }
                    SecurityPage { visible: win.page === 6 }
                    AboutPage { visible: win.page === 7 }
                }
            }
        }
    }
}
