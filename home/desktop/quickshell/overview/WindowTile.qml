import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common

Item {
    id: root

    required property var toplevel
    property bool selected: false
    property int order: 0
    property int titleHeight: 40
    property real enter: 0

    readonly property var ipc: toplevel?.lastIpcObject ?? {}
    readonly property string appClass: ipc.class ?? ""
    readonly property string icon: {
        const entry = DesktopEntries.heuristicLookup(root.appClass);
        return Quickshell.iconPath(entry?.icon ?? root.appClass.toLowerCase(), true);
    }
    readonly property string appName: DesktopEntries.heuristicLookup(root.appClass)?.name ?? root.appClass.split(".").pop()
    readonly property bool hovered: ma.containsMouse
    readonly property bool lit: root.hovered || root.selected

    property real dx: 0
    property real dy: 0
    readonly property bool dragging: ma.dragging

    signal activated
    signal closeRequested
    signal dragMoved(point at)
    signal dropped(point at)

    z: dragging ? 10 : 0
    opacity: enter

    Component.onCompleted: intro.start()

    SequentialAnimation {
        id: intro

        PauseAnimation {
            duration: 60 + root.order * 40
        }
        NumberAnimation {
            target: root
            property: "enter"
            from: 0
            to: 1
            duration: 480
            easing.type: Easing.OutExpo
        }
    }

    Behavior on x {
        enabled: !root.dragging
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutExpo
        }
    }
    Behavior on y {
        enabled: !root.dragging
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutExpo
        }
    }
    Behavior on width {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutExpo
        }
    }
    Behavior on height {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutExpo
        }
    }

    Item {
        id: body

        width: parent.width
        height: parent.height
        transform: Translate {
            x: root.dx
            y: root.dy + (1 - root.enter) * 22 + (root.hovered && !root.dragging ? -4 : 0)

            Behavior on y {
                enabled: !root.dragging
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutExpo
                }
            }
        }
        scale: root.dragging ? 0.6 : (0.95 + 0.05 * root.enter) * (ma.pressed ? 0.97 : 1)
        transformOrigin: Item.Center
        opacity: root.dragging ? 0.9 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutExpo
            }
        }

        Rectangle {
            id: shadowSrc

            anchors.fill: card
            radius: card.radius
            color: "#000000"
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#000000"
                shadowOpacity: root.hovered || root.dragging ? 0.6 : 0.4
                shadowBlur: 1
                shadowVerticalOffset: root.hovered ? 16 : 10
                shadowScale: 0.97
                autoPaddingEnabled: true
            }
        }

        ClippingRectangle {
            id: card

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                bottom: parent.bottom
                bottomMargin: root.titleHeight
            }
            radius: 14
            color: Theme.raised

            Rectangle {
                visible: !view.hasContent
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.alpha(Theme.bright, 0.06)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(Theme.bright, 0.01)
                    }
                }
            }

            ScreencopyView {
                id: view

                anchors.fill: parent
                captureSource: root.toplevel?.wayland ?? null
                live: true
                constraintSize: Qt.size(card.width, card.height)
            }

            Column {
                visible: !view.hasContent
                anchors.centerIn: parent
                spacing: 14

                IconImage {
                    visible: root.icon !== ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    implicitSize: Math.round(Math.max(24, Math.min(72, card.height / 3, card.width / 3)))
                    source: root.icon
                }

                BarText {
                    visible: card.height > 120
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, card.width - 32)
                    text: root.appName.toUpperCase()
                    elide: Text.ElideRight
                    font.pixelSize: 10
                    font.letterSpacing: 1.4
                    weight: 600
                    color: Theme.dim
                }
            }
        }

        Rectangle {
            anchors.fill: card
            anchors.margins: root.selected ? -3 : 0
            radius: card.radius - anchors.margins
            color: "transparent"
            border.width: root.selected ? 2 : 1
            border.color: root.selected ? Theme.bright : Qt.alpha(Theme.bright, root.hovered ? 0.3 : 0.1)

            Behavior on border.color {
                ColorAnimation {
                    duration: 200
                }
            }
        }

        Row {
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 6
            }
            width: Math.min(implicitWidth, parent.width)
            height: 22
            spacing: 8

            IconImage {
                visible: root.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 16
                source: root.icon
            }

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, body.width - 28)
                text: root.toplevel?.title || root.appClass
                elide: Text.ElideRight
                font.pixelSize: 13
                font.letterSpacing: -0.1
                weight: root.selected ? 560 : 480
                color: root.lit ? Theme.bright : Theme.text

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }
        }

        Rectangle {
            id: closeBtn

            anchors {
                top: card.top
                right: card.right
                margins: 10
            }
            width: 26
            height: 26
            radius: 13
            color: closeMa.containsMouse ? Theme.hot : Qt.alpha(Theme.ground, 0.78)
            border.width: 1
            border.color: closeMa.containsMouse ? Theme.hot : Qt.alpha(Theme.bright, 0.16)
            opacity: root.hovered && !root.dragging ? 1 : 0
            visible: opacity > 0
            scale: closeMa.pressed ? 0.9 : root.hovered ? 1 : 0.8
            z: 2

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutExpo
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }

            BarText {
                anchors.centerIn: parent
                text: Glyph.close
                font.pixelSize: Theme.size + 2
                color: closeMa.containsMouse ? Theme.ground : Theme.text
            }

            MouseArea {
                id: closeMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.closeRequested()
            }
        }
    }

    MouseArea {
        id: ma

        property point start
        property bool dragging: false
        property bool moved: false

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: e => {
            start = Qt.point(e.x, e.y);
            moved = false;
        }
        onPositionChanged: e => {
            if (!(e.buttons & Qt.LeftButton))
                return;
            if (!dragging && Math.hypot(e.x - start.x, e.y - start.y) > 8) {
                dragging = true;
                moved = true;
            }
            if (dragging) {
                root.dx = e.x - start.x;
                root.dy = e.y - start.y;
                root.dragMoved(mapToItem(null, e.x, e.y));
            }
        }
        onReleased: e => {
            if (dragging) {
                root.dropped(mapToItem(null, e.x, e.y));
                dragging = false;
                root.dx = 0;
                root.dy = 0;
            }
        }
        onClicked: e => {
            if (moved)
                return;
            if (e.button === Qt.MiddleButton)
                root.closeRequested();
            else
                root.activated();
        }
    }
}
