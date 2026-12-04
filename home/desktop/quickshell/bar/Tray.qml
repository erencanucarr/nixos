import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.common

Rectangle {
    id: root

    readonly property bool expanded: hover.hovered || menuOpen
    property bool menuOpen: false

    readonly property var items: SystemTray.items.values

    readonly property var menuOnlyIds: ["nm-applet"]

    readonly property int slot: Theme.barHeight - 2 * Theme.gap

    implicitWidth: row.implicitWidth
    implicitHeight: slot
    color: Theme.card
    radius: Theme.radius + 2
    border.width: 1
    border.color: Theme.edge
    clip: true

    HoverHandler {
        id: hover
    }

    Row {
        id: row
        height: parent.height

        Repeater {
            model: root.items

            delegate: Item {
                id: item

                required property var modelData

                width: root.expanded ? root.slot + 2 : 0
                height: root.slot
                opacity: root.expanded ? 1 : 0
                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutExpo
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Item {
                    width: root.slot + 2
                    height: root.slot
                    scale: itemArea.pressed ? 0.97 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: 140
                            easing.type: Easing.OutExpo
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: Theme.radius
                        color: itemArea.containsMouse || menu.visible ? Qt.alpha(Theme.bright, menu.visible ? 0.11 : 0.06) : Qt.alpha(Theme.bright, 0)

                        Behavior on color {
                            ColorAnimation {
                                duration: 140
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 16
                        source: item.modelData.icon
                        opacity: item.modelData.status === Status.Passive ? 0.5 : 1
                    }

                    MouseArea {
                        id: itemArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        onClicked: e => {
                            if (e.button === Qt.MiddleButton)
                                item.modelData.secondaryActivate();
                            else if (item.modelData.hasMenu && (e.button === Qt.RightButton || item.modelData.onlyMenu || root.menuOnlyIds.includes(item.modelData.id)))
                                menu.open();
                            else
                                item.modelData.activate();
                        }
                    }

                    QsMenuAnchor {
                        id: menu
                        menu: item.modelData.menu
                        anchor.item: item
                        anchor.edges: Edges.Bottom
                        anchor.gravity: Edges.Bottom
                        onVisibleChanged: root.menuOpen = visible
                    }
                }
            }
        }

        Item {
            width: root.slot + 4
            height: root.slot

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: Theme.radius
                color: root.expanded ? Qt.alpha(Theme.bright, 0.06) : Qt.alpha(Theme.bright, 0)

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }
            }

            BarText {
                anchors.centerIn: parent
                text: Glyph.chevronLeft
                color: root.expanded ? Theme.bright : Theme.dim
                font.pixelSize: Theme.size + 1
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutExpo
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
            }
        }
    }
}
