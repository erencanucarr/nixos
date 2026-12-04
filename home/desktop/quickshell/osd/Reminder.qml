import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common

PanelWindow {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int cardWidth: 356

    function dayLabel(dateKey: string): string {
        const now = new Date();
        if (dateKey === Notes.key(now))
            return "Bugün";
        const p = dateKey.split("-").map(Number);
        if (p.length !== 3)
            return dateKey;
        const d = new Date(p[0], p[1] - 1, p[2]);
        const y = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);
        if (dateKey === Notes.key(y))
            return "Dün";
        return Qt.locale("tr_TR").toString(d, "d MMMM dddd");
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    WlrLayershell.namespace: "ecu-reminder"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: Theme.barHeight + 8
    implicitWidth: root.cardWidth + 24
    implicitHeight: stack.implicitHeight + 24
    color: "transparent"

    Column {
        id: stack

        x: 12
        width: root.cardWidth
        spacing: 8

        Repeater {
            model: Notes.due

            delegate: Item {
                id: slot

                required property var modelData

                property real enter: 0
                property bool leaving: false
                property var pending: null

                function leave(action: var): void {
                    if (slot.leaving)
                        return;
                    slot.leaving = true;
                    slot.pending = action;
                    out.start();
                }

                width: stack.width
                height: card.implicitHeight
                opacity: slot.enter
                enabled: !slot.leaving

                Component.onCompleted: slot.enter = 1

                Behavior on enter {
                    enabled: !slot.leaving
                    NumberAnimation {
                        duration: 420
                        easing.type: Easing.OutExpo
                    }
                }

                transform: Translate {
                    y: (1 - slot.enter) * -18
                }

                SequentialAnimation {
                    id: out

                    NumberAnimation {
                        target: slot
                        property: "enter"
                        to: 0
                        duration: 200
                        easing.type: Easing.InCubic
                    }
                    ScriptAction {
                        script: slot.pending()
                    }
                }

                Rectangle {
                    id: card

                    width: parent.width
                    implicitHeight: body.implicitHeight + 28
                    radius: 12
                    color: hover.hovered ? Theme.hoverRaised : Theme.raised
                    border.width: 1
                    border.color: Theme.edge

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    HoverHandler {
                        id: hover
                    }

                    ColumnLayout {
                        id: body

                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 14
                        }
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Bell {
                                Layout.alignment: Qt.AlignVCenter
                                live: !slot.leaving
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 2

                                BarText {
                                    text: "HATIRLATMA"
                                    font.pixelSize: 10
                                    font.letterSpacing: 0.8
                                    weight: 600
                                    color: Theme.dim
                                }

                                BarText {
                                    Layout.fillWidth: true
                                    text: root.dayLabel(slot.modelData.date ?? "")
                                    elide: Text.ElideRight
                                    font.pixelSize: root.fs - 2
                                    weight: 520
                                    color: Theme.text
                                }
                            }

                            BarText {
                                Layout.alignment: Qt.AlignVCenter
                                visible: !!slot.modelData.time
                                text: slot.modelData.time ?? ""
                                font.pixelSize: 34
                                font.letterSpacing: -1.6
                                weight: 300
                                color: Theme.bright
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.topMargin: 12
                            Layout.bottomMargin: 11
                            implicitHeight: 1
                            color: Qt.alpha(Theme.edge, 0.8)
                        }

                        BarText {
                            Layout.fillWidth: true
                            text: slot.modelData.text
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            font.pixelSize: root.fs
                            font.letterSpacing: -0.1
                            lineHeight: 1.12
                            weight: 560
                            color: Theme.bright
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 14
                            spacing: 6

                            Action {
                                label: "10 dk ertele"
                                onClicked: slot.leave(() => Notes.snooze(slot.modelData.date, slot.modelData.id, 10))
                            }
                            Action {
                                label: "1 sa ertele"
                                onClicked: slot.leave(() => Notes.snooze(slot.modelData.date, slot.modelData.id, 60))
                            }
                            Action {
                                label: "Tamam"
                                primary: true
                                onClicked: slot.leave(() => Notes.dismiss(slot.modelData.id))
                            }
                        }
                    }
                }
            }
        }
    }

    component Bell: Item {
        id: bell

        property bool live: true

        implicitWidth: 36
        implicitHeight: 36

        Rectangle {
            id: pulse

            anchors.centerIn: parent
            width: 36
            height: 36
            radius: 10
            color: "transparent"
            border.width: 1.5
            border.color: Theme.bright
            opacity: 0

            SequentialAnimation {
                running: bell.live
                loops: Animation.Infinite

                PauseAnimation {
                    duration: 300
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: pulse
                        property: "scale"
                        from: 1
                        to: 1.5
                        duration: 1500
                        easing.type: Easing.OutExpo
                    }
                    NumberAnimation {
                        target: pulse
                        property: "opacity"
                        from: 0.45
                        to: 0
                        duration: 1500
                        easing.type: Easing.OutCubic
                    }
                }
                PauseAnimation {
                    duration: 900
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 10
            color: Theme.bright

            BarText {
                id: glyph

                anchors.centerIn: parent
                text: Glyph.bell
                font.pixelSize: 19
                color: Theme.ground
                transformOrigin: Item.Top

                SequentialAnimation {
                    running: true

                    PauseAnimation {
                        duration: 220
                    }
                    NumberAnimation {
                        target: glyph
                        property: "rotation"
                        to: 16
                        duration: 90
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: glyph
                        property: "rotation"
                        to: -12
                        duration: 140
                        easing.type: Easing.InOutCubic
                    }
                    NumberAnimation {
                        target: glyph
                        property: "rotation"
                        to: 7
                        duration: 130
                        easing.type: Easing.InOutCubic
                    }
                    NumberAnimation {
                        target: glyph
                        property: "rotation"
                        to: 0
                        duration: 260
                        easing.type: Easing.OutBack
                    }
                }
            }
        }
    }

    component Action: Rectangle {
        id: act

        property string label
        property bool primary: false
        signal clicked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 30
        radius: 8
        color: act.primary ? (actMa.containsMouse ? Qt.alpha(Theme.bright, 0.86) : Theme.bright) : actMa.containsMouse ? Theme.selRaised : Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: act.primary ? Theme.bright : Theme.edge
        scale: actMa.pressed ? 0.96 : 1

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

        BarText {
            anchors.centerIn: parent
            width: parent.width - 12
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: act.label
            font.pixelSize: root.fs - 3
            weight: 620
            color: act.primary ? Theme.ground : actMa.containsMouse ? Theme.bright : Theme.text

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        MouseArea {
            id: actMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: act.clicked()
        }
    }
}
