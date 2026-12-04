import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property int inner: 380 - 2 * 14

    readonly property var players: AudioNodes.outStreams.filter(n => !!n.audio)

    function appIcon(n: var): string {
        const p = n.properties;
        const bin = (p["application.process.binary"] ?? "").replace(/^\./, "").replace(/-wrapped$/, "").toLowerCase();
        for (const name of [p["application.icon-name"], bin, (p["application.name"] ?? "").toLowerCase()]) {
            const path = name ? Quickshell.iconPath(name, true) : "";
            if (path)
                return path;
        }
        return "";
    }

    alignRight: true
    contentWidth: 380
    contentHeight: main.implicitHeight + 28

    Behavior on contentHeight {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    PwObjectTracker {
        objects: root.players
    }

    Item {
        anchors.fill: parent
        clip: true

        ColumnLayout {
            id: main

            x: 14
            y: 14
            width: root.inner
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: backRow.implicitWidth + 16
                    implicitHeight: 26
                    radius: 13
                    color: backMa.containsMouse ? Theme.selRaised : Theme.hoverRaised
                    border.width: 1
                    border.color: Theme.edge

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    Row {
                        id: backRow
                        anchors.centerIn: parent
                        spacing: 4

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Glyph.chevronLeft
                            font.pixelSize: root.fs - 1
                            color: Theme.text
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Ses"
                            font.pixelSize: root.fs - 3
                            weight: 600
                            color: Theme.text
                        }
                    }

                    MouseArea {
                        id: backMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Panels.popup = `audio@${root.screenName}`
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: "Uygulamalar"
                    font.pixelSize: root.fs + 1
                    weight: 680
                    color: Theme.bright
                }

                BarText {
                    visible: root.players.length > 0
                    Layout.rightMargin: 4
                    text: root.players.length === 1 ? "1 uygulama" : `${root.players.length} uygulama`
                    font.pixelSize: root.fs - 4
                    weight: 560
                    color: Theme.dim
                }
            }

            Group {
                Item {
                    visible: root.players.length === 0
                    Layout.fillWidth: true
                    implicitHeight: 84

                    Column {
                        anchors.centerIn: parent
                        spacing: 6

                        BarText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Glyph.volOff
                            font.pixelSize: root.fs + 6
                            color: Qt.alpha(Theme.dim, 0.6)
                        }

                        BarText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Şu an ses çalan uygulama yok."
                            font.pixelSize: root.fs - 3
                            weight: 520
                            color: Theme.dim
                        }
                    }
                }

                Repeater {
                    model: root.players

                    delegate: Item {
                        id: app

                        required property var modelData
                        required property int index
                        readonly property var audio: modelData.audio
                        readonly property bool muted: app.audio?.muted ?? false
                        readonly property real volume: app.audio?.volume ?? 0
                        readonly property string icon: root.appIcon(modelData)
                        readonly property string name: AudioNodes.appName(modelData)
                        readonly property string media: modelData.properties["media.name"] ?? ""
                        readonly property bool last: app.index === root.players.length - 1

                        Layout.fillWidth: true
                        implicitHeight: 64

                        Rectangle {
                            anchors.fill: parent
                            radius: 8
                            color: rowHover.hovered ? Qt.alpha(Theme.hoverRaised, 0.6) : Qt.alpha(Theme.hoverRaised, 0)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }

                        HoverHandler {
                            id: rowHover
                        }

                        Rectangle {
                            visible: !app.last
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 56
                            anchors.rightMargin: 10
                            height: 1
                            color: Qt.alpha(Theme.edge, 0.8)
                        }

                        Rectangle {
                            id: tile
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 38
                            height: 38
                            radius: 10
                            color: app.muted ? Qt.alpha(Theme.hot, tileMa.containsMouse ? 0.2 : 0.12) : tileMa.containsMouse ? Theme.selRaised : Theme.hoverRaised
                            border.width: 1
                            border.color: app.muted ? Qt.alpha(Theme.hot, 0.4) : Theme.edge
                            scale: tileMa.pressed ? 0.92 : 1

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                            Behavior on scale {
                                NumberAnimation {
                                    duration: 160
                                    easing.type: Easing.OutBack
                                }
                            }

                            IconImage {
                                visible: app.icon !== ""
                                anchors.centerIn: parent
                                implicitSize: 22
                                source: app.icon
                                opacity: app.muted ? 0.35 : 1

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 140
                                    }
                                }
                            }

                            BarText {
                                visible: app.icon === ""
                                anchors.centerIn: parent
                                text: app.muted ? Glyph.volOff : Glyph.volMid
                                font.pixelSize: root.fs + 3
                                color: app.muted ? Theme.hot : Theme.text
                            }

                            Rectangle {
                                visible: app.icon !== "" && app.muted
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.rightMargin: -4
                                anchors.bottomMargin: -4
                                width: 18
                                height: 18
                                radius: 9
                                color: Theme.raised
                                border.width: 1
                                border.color: Qt.alpha(Theme.hot, 0.5)

                                BarText {
                                    anchors.centerIn: parent
                                    text: Glyph.volOff
                                    font.pixelSize: root.fs - 4
                                    color: Theme.hot
                                }
                            }

                            MouseArea {
                                id: tileMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (app.audio)
                                    app.audio.muted = !app.muted
                            }
                        }

                        Item {
                            anchors.left: tile.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            height: 46

                            BarText {
                                id: appName
                                anchors.left: parent.left
                                anchors.top: parent.top
                                width: Math.min(implicitWidth, parent.width - readout.width - 12)
                                text: app.name
                                elide: Text.ElideRight
                                font.pixelSize: root.fs - 2
                                weight: 620
                                color: app.muted ? Theme.dim : Theme.bright
                            }

                            BarText {
                                anchors.left: appName.right
                                anchors.leftMargin: 8
                                anchors.right: readout.left
                                anchors.rightMargin: 10
                                anchors.baseline: appName.baseline
                                visible: app.media !== "" && app.media !== app.name
                                text: app.media
                                elide: Text.ElideRight
                                font.pixelSize: root.fs - 4
                                weight: 500
                                color: Theme.dim
                            }

                            Item {
                                id: readout
                                anchors.right: parent.right
                                anchors.top: parent.top
                                width: app.muted ? mutedText.implicitWidth : pct.implicitWidth + pctSign.implicitWidth + 1
                                height: appName.height

                                BarText {
                                    id: pct
                                    visible: !app.muted
                                    anchors.right: pctSign.left
                                    anchors.rightMargin: 1
                                    anchors.baseline: pctSign.baseline
                                    text: Math.round(fader.shown * 100)
                                    font.pixelSize: root.fs - 1
                                    weight: 560
                                    color: Theme.text
                                }

                                BarText {
                                    id: pctSign
                                    visible: !app.muted
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "%"
                                    font.pixelSize: root.fs - 4
                                    weight: 560
                                    color: Theme.dim
                                }

                                BarText {
                                    id: mutedText
                                    visible: app.muted
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Sessiz"
                                    font.pixelSize: root.fs - 4
                                    weight: 650
                                    color: Theme.hot
                                }
                            }

                            Fader {
                                id: fader
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                value: app.muted ? 0 : app.volume
                                muted: app.muted
                                onMoved: fraction => {
                                    if (!app.audio)
                                        return;
                                    app.audio.muted = false;
                                    app.audio.volume = fraction;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component Group: Rectangle {
        default property alias rows: grpCol.data

        Layout.fillWidth: true
        implicitHeight: grpCol.implicitHeight + 8
        radius: 12
        color: Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: Theme.edge

        ColumnLayout {
            id: grpCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 4
            }
            spacing: 0
        }
    }

    component Fader: Item {
        id: fd

        property real value: 0
        property bool muted: false
        signal moved(real fraction)

        readonly property bool dragging: fdMa.pressed
        readonly property bool active: fdMa.containsMouse || fdMa.pressed
        property real shown: Math.max(0, Math.min(1, fd.value))
        readonly property real cx: 7 + (fd.width - 14) * fd.shown

        function report(f: real): void {
            fd.moved(Math.max(0, Math.min(1, f)));
        }

        Behavior on shown {
            enabled: !fd.dragging
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        implicitHeight: 20

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: fd.active ? 7 : 5
            radius: height / 2
            color: Qt.alpha(Theme.bright, 0.08)

            Behavior on height {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                width: Math.max(parent.height, fd.cx)
                height: parent.height
                radius: height / 2
                color: fd.muted ? Qt.alpha(Theme.dim, 0.45) : fd.active ? Theme.bright : Theme.text

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: fd.cx - width / 2
            width: fd.active ? 26 : 14
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.bright, fd.muted ? 0 : 0.1)
            opacity: fd.active ? 1 : 0

            Behavior on width {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                }
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: fd.cx - width / 2
            width: fd.active ? 16 : 12
            height: width
            radius: width / 2
            color: fd.muted ? Theme.dim : Theme.bright
            border.width: 2
            border.color: Qt.alpha(Theme.ground, 0.55)

            Behavior on width {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutBack
                }
            }
        }

        MouseArea {
            id: fdMa
            anchors.fill: parent
            anchors.topMargin: -4
            anchors.bottomMargin: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: e => fd.report((e.x - 7) / (fd.width - 14))
            onPositionChanged: e => {
                if (pressed)
                    fd.report((e.x - 7) / (fd.width - 14));
            }
            onWheel: e => fd.report(fd.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }
}
