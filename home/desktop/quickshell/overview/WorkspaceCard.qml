import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.common

Item {
    id: root

    required property int workspaceId
    required property var monitor
    property bool shown: false
    property bool current: false
    property bool dropTarget: false
    property int order: 0
    property real enter: 0

    readonly property var windows: Hyprland.toplevels.values.filter(t => t.workspace?.id === root.workspaceId)
    readonly property bool empty: root.windows.length === 0
    readonly property var icons: root.windows.slice(0, 4).map(t => {
        const cls = t.lastIpcObject?.class ?? "";
        const entry = DesktopEntries.heuristicLookup(cls);
        return Quickshell.iconPath(entry?.icon ?? cls.toLowerCase(), true);
    })
    readonly property int extra: Math.max(0, root.windows.length - 4)
    readonly property color ink: root.shown ? Theme.ground : root.empty ? Theme.dim : ma.containsMouse ? Theme.bright : Theme.text

    signal clicked

    width: root.empty ? 38 : content.implicitWidth + 30
    height: 38
    opacity: enter

    Behavior on width {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutExpo
        }
    }

    Component.onCompleted: intro.start()

    SequentialAnimation {
        id: intro

        PauseAnimation {
            duration: 40 + root.order * 35
        }
        NumberAnimation {
            target: root
            property: "enter"
            from: 0
            to: 1
            duration: 360
            easing.type: Easing.OutExpo
        }
    }

    Item {
        id: body

        anchors.fill: parent
        scale: ma.pressed ? 0.97 : 1

        transform: Translate {
            y: (1 - root.enter) * 8 + (ma.containsMouse && !root.shown ? -2 : 0)

            Behavior on y {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutExpo
                }
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.dropTarget ? Qt.alpha(Theme.bright, 0.14) : ma.containsMouse && !root.shown ? Qt.alpha(Theme.bright, 0.07) : "transparent"
            border.width: root.dropTarget ? 1.5 : 0
            border.color: Theme.bright

            Behavior on color {
                ColorAnimation {
                    duration: 180
                }
            }
        }

        Row {
            id: content

            anchors.centerIn: parent
            spacing: 10

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.workspaceId
                font.pixelSize: 13
                weight: root.shown ? 640 : 540
                color: root.ink

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }

            Row {
                visible: !root.empty
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                Repeater {
                    model: root.icons

                    delegate: Item {
                        required property string modelData

                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18

                        IconImage {
                            visible: parent.modelData !== ""
                            anchors.fill: parent
                            source: parent.modelData
                        }

                        Rectangle {
                            visible: parent.modelData === ""
                            anchors.centerIn: parent
                            width: 12
                            height: 12
                            radius: 3.5
                            color: Qt.alpha(root.ink, 0.35)
                        }
                    }
                }

                BarText {
                    visible: root.extra > 0
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 1
                    text: `+${root.extra}`
                    font.pixelSize: 11
                    weight: 560
                    color: root.shown ? Qt.alpha(Theme.ground, 0.6) : Theme.dim
                }
            }
        }

        Rectangle {
            visible: root.current && !root.shown
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 3
            }
            width: 4
            height: 4
            radius: 2
            color: Theme.bright
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
