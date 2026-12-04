import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.common

Rectangle {
    id: root

    required property var screen

    readonly property var list: [...Hyprland.workspaces.values].filter(w => w.id > 0 && w.monitor?.name === root.screen.name).sort((a, b) => a.id - b.id)

    readonly property bool hasActive: root.list.some(w => w.active)

    property real aimLeft: 0
    property real aimRight: 0
    property real pillLeft: 0
    property real pillRight: 0
    property bool placed: false

    function aim(left: real, right: real): void {
        root.aimLeft = left;
        root.aimRight = right;
        Qt.callLater(root.glide);
    }

    function glide(): void {
        if (!root.placed) {
            root.pillLeft = root.aimLeft;
            root.pillRight = root.aimRight;
            root.placed = true;
            return;
        }
        const forward = root.aimLeft > root.pillLeft;
        leftAnim.duration = forward ? 340 : 200;
        rightAnim.duration = forward ? 200 : 340;
        leftAnim.easing.type = forward ? Easing.OutBack : Easing.OutCubic;
        rightAnim.easing.type = forward ? Easing.OutCubic : Easing.OutBack;
        leftAnim.to = root.aimLeft;
        rightAnim.to = root.aimRight;
        leftAnim.restart();
        rightAnim.restart();
    }

    implicitWidth: row.implicitWidth + 4
    implicitHeight: Theme.barHeight - 2 * Theme.gap
    color: Theme.card
    radius: Theme.radius + 2
    border.width: 1
    border.color: Theme.edge

    NumberAnimation {
        id: leftAnim
        target: root
        property: "pillLeft"
        easing.overshoot: 1.1
    }

    NumberAnimation {
        id: rightAnim
        target: root
        property: "pillRight"
        easing.overshoot: 1.1
    }

    Item {
        anchors.fill: parent
        anchors.margins: 2

        Rectangle {
            visible: root.hasActive && root.placed
            x: Math.min(root.pillLeft, root.pillRight)
            width: Math.abs(root.pillRight - root.pillLeft)
            height: parent.height
            radius: Theme.radius
            color: Theme.bright
            border.width: 1
            border.color: Theme.bright
        }

        Row {
            id: row
            height: parent.height

            Repeater {
                model: root.list

                delegate: Item {
                    id: slot

                    required property var modelData
                    required property int index

                    readonly property bool shown: modelData.active
                    readonly property bool urgent: modelData.urgent && !shown
                    readonly property bool occupied: (modelData.toplevels?.values?.length ?? 0) > 0

                    width: Math.max(22, label.implicitWidth + 14)
                    height: row.height

                    function report(): void {
                        if (slot.shown)
                            root.aim(slot.x, slot.x + slot.width);
                    }

                    onShownChanged: slot.report()
                    onXChanged: slot.report()
                    onWidthChanged: slot.report()
                    Component.onCompleted: slot.report()

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radius
                        color: area.containsMouse && !slot.shown ? Qt.alpha(Theme.bright, 0.06) : Qt.alpha(Theme.bright, 0)

                        Behavior on color {
                            ColorAnimation {
                                duration: 140
                            }
                        }
                    }

                    BarText {
                        id: label
                        anchors.centerIn: parent
                        text: slot.modelData.name
                        weight: slot.shown ? 650 : 520
                        color: slot.urgent ? Theme.hot : slot.shown ? Theme.ground : area.containsMouse ? Theme.bright : slot.occupied ? Theme.text : Qt.alpha(Theme.dim, 0.7)

                        Behavior on color {
                            ColorAnimation {
                                duration: 160
                            }
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.rightMargin: 3
                        anchors.topMargin: 3
                        width: 4
                        height: 4
                        radius: 2
                        color: Theme.hot
                        opacity: slot.urgent ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 160
                            }
                        }
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: slot.modelData.activate()
                    }
                }
            }
        }
    }
}
