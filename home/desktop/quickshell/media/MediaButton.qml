import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.common

BarModule {
    id: root

    required property string screenName

    readonly property bool open: Panels.popup === `media@${root.screenName}`
    property string selectedId: ""
    readonly property var player: Mpris.players.values.find(p => p.dbusName === root.selectedId) ?? Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool playing: root.player?.isPlaying ?? false
    readonly property string label: root.clip([root.player?.trackArtist ?? "", root.player?.trackTitle ?? ""].filter(s => s !== "").join(" - "), 32)

    function clip(s: string, n: int): string {
        return s.length > n ? s.slice(0, n - 1) + "…" : s;
    }

    visible: player !== null
    selected: open

    onClicked: button => {
        if (button === Qt.MiddleButton)
            root.player?.togglePlaying();
        else
            Panels.togglePopup("media", root.screenName);
    }
    onScrolled: delta => {
        const p = root.player;
        if (!p)
            return;
        if (delta > 0)
            p.canGoPrevious ? p.previous() : p.canSeek && p.seek(-5);
        else
            p.canGoNext ? p.next() : p.canSeek && p.seek(5);
    }

    onVisibleChanged: if (!visible && root.open)
        Panels.popup = ""

    Component.onCompleted: caption.text = root.label

    onLabelChanged: {
        if (!caption.text) {
            caption.text = root.label;
            return;
        }
        swap.restart();
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: 12

        Row {
            id: eq

            anchors.centerIn: parent
            spacing: 2
            height: 12
            opacity: root.playing ? 1 : 0
            scale: root.playing ? 1 : 0.5

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutBack
                }
            }

            Repeater {
                model: [[0.95, 0.35, 420], [0.45, 1, 360], [0.8, 0.4, 500]]

                delegate: Rectangle {
                    id: bar

                    required property var modelData

                    anchors.bottom: parent.bottom
                    width: 2
                    radius: 1
                    height: 3
                    color: Theme.text

                    SequentialAnimation on height {
                        running: root.playing && root.visible
                        loops: Animation.Infinite
                        onRunningChanged: if (!running)
                            bar.height = 3
                        NumberAnimation {
                            to: 12 * bar.modelData[0]
                            duration: bar.modelData[2]
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 12 * bar.modelData[1]
                            duration: bar.modelData[2] * 0.8
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 3
                            duration: bar.modelData[2] * 0.7
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }

        BarText {
            anchors.centerIn: parent
            text: Glyph.pause
            color: Theme.dim
            opacity: root.playing ? 0 : 1
            scale: root.playing ? 0.5 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutBack
                }
            }
        }
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: caption.implicitWidth
        implicitHeight: caption.implicitHeight
        clip: true

        Behavior on implicitWidth {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        BarText {
            id: caption

            property real shift: 0

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: caption.shift
            color: root.playing ? Theme.text : Theme.dim

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }

        SequentialAnimation {
            id: swap

            ParallelAnimation {
                NumberAnimation {
                    target: caption
                    property: "opacity"
                    to: 0
                    duration: 120
                    easing.type: Easing.InCubic
                }
                NumberAnimation {
                    target: caption
                    property: "shift"
                    to: -4
                    duration: 120
                    easing.type: Easing.InCubic
                }
            }
            ScriptAction {
                script: {
                    caption.text = root.label;
                    caption.shift = 4;
                }
            }
            ParallelAnimation {
                NumberAnimation {
                    target: caption
                    property: "opacity"
                    to: 1
                    duration: 200
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: caption
                    property: "shift"
                    to: 0
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    LazyLoader {
        active: root.open

        MediaMenu {
            key: "media"
            anchorItem: root
            screenName: root.screenName
            player: root.player
            onPicked: id => root.selectedId = id
        }
    }
}
