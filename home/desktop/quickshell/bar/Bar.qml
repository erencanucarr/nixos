import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import qs.weather
import qs.audio
import qs.clip
import qs.common
import qs.media
import qs.notif
import qs.net
import qs.shot
import qs.tailscale

PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "ecu-bar"
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.ground

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: 1
        color: Theme.line
    }

    Row {
        anchors {
            left: parent.left
            leftMargin: Theme.gap + 2
            verticalCenter: parent.verticalCenter
        }
        spacing: 6

        BarModule {
            selected: Panels.drawerOpen
            onClicked: Panels.toggleDrawer()

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: Glyph.apps
                color: Panels.drawerOpen ? Theme.bright : Theme.text
                font.pixelSize: Theme.size + 2
            }
        }

        Workspaces {
            screen: root.modelData
        }

        MediaButton {
            screenName: root.modelData.name
        }
    }

    Group {
        x: Math.round((root.width - clock.width) / 2)
        anchors.verticalCenter: parent.verticalCenter

        Clock {
            id: clock
            bordered: false
            screenName: root.modelData.name
        }

        Hairline {
            visible: weather.visible
        }

        WeatherButton {
            id: weather
            bordered: false
            screenName: root.modelData.name
        }
    }

    Row {
        anchors {
            right: parent.right
            rightMargin: Theme.gap + 2
            verticalCenter: parent.verticalCenter
        }
        spacing: 6

        RecButton {}

        Tray {}

        Group {
            ClipButton {
                bordered: false
                screenName: root.modelData.name
            }

            TailscaleButton {
                bordered: false
                screenName: root.modelData.name
            }

            Bell {
                bordered: false
                screenName: root.modelData.name
            }

            Hairline {}

            NetButton {
                bordered: false
                screenName: root.modelData.name
            }

            Volume {
                bordered: false
                screenName: root.modelData.name
            }

            Hairline {}

            BarModule {
                id: powerButton

                readonly property bool open: Panels.popup === `power@${root.modelData.name}`

                bordered: false
                selected: open
                onClicked: Panels.togglePopup("power", root.modelData.name)

                BarText {
                    visible: PowerProfiles.profile !== PowerProfile.Balanced
                    anchors.verticalCenter: parent.verticalCenter
                    text: PowerProfiles.profile === PowerProfile.Performance ? Glyph.perf : Glyph.saver
                    color: PowerProfiles.profile === PowerProfile.Performance ? Theme.hot : Theme.green
                    font.pixelSize: Theme.size + 1
                }

                BarText {
                    visible: Panels.awake
                    anchors.verticalCenter: parent.verticalCenter
                    text: Glyph.awake
                    color: Theme.text
                    font.pixelSize: Theme.size + 1
                }

                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Glyph.power
                    color: powerButton.open || powerButton.hovered ? Theme.bright : Theme.dim
                    font.pixelSize: Theme.size + 1

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }
                }

                LazyLoader {
                    active: powerButton.open

                    Power {
                        key: "power"
                        anchorItem: powerButton
                        screenName: root.modelData.name
                    }
                }
            }
        }
    }

    IdleInhibitor {
        window: root
        enabled: Panels.awake
    }

    component Group: Rectangle {
        default property alias content: groupRow.data

        implicitWidth: groupRow.implicitWidth
        implicitHeight: Theme.barHeight - 2 * Theme.gap
        radius: Theme.radius + 2
        color: Theme.card
        border.width: 1
        border.color: Theme.edge

        Row {
            id: groupRow
            height: parent.height
        }
    }

    component Hairline: Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 12
        color: Theme.edge
    }
}
