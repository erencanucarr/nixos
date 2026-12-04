import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common

PanelWindow {
    id: root

    readonly property int maxVisible: 5
    readonly property int peekDepth: 3
    readonly property int peek: 14
    readonly property int gap: 8
    readonly property int cardWidth: 356
    readonly property int moreHeight: 28

    property bool expanded: false
    property real stackHeight: 0
    property real fullHeight: 0
    property int hiddenCount: 0

    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    function relayout(): void {
        const items = [];
        for (let i = 0; i < rep.count; i++) {
            const it = rep.itemAt(i);
            if (it && !it.leaving)
                items.push(it);
        }
        const frontH = items.length ? items[0].naturalHeight : 0;
        let y = 0;
        let full = 0;
        items.forEach((it, k) => {
            const shown = k < root.maxVisible;
            if (shown)
                full = y + it.naturalHeight;
            if (root.expanded) {
                it.ty = y;
                it.th = it.naturalHeight;
                it.tscale = 1;
                it.tcontent = 1;
                it.tshade = 0;
                it.tvis = shown ? 1 : 0;
            } else {
                it.ty = k * root.peek;
                it.th = k === 0 ? it.naturalHeight : frontH;
                it.tscale = 1 - 0.05 * k;
                it.tcontent = k === 0 ? 1 : 0;
                it.tshade = Math.min(0.5, 0.22 * k);
                it.tvis = k < root.peekDepth ? 1 : 0;
            }
            if (shown)
                y += it.naturalHeight + root.gap;
        });
        root.hiddenCount = Math.max(0, items.length - root.maxVisible);
        root.fullHeight = full + (root.hiddenCount > 0 ? root.gap + root.moreHeight : 0);
        root.stackHeight = root.expanded ? root.fullHeight : frontH + Math.min(items.length - 1, root.peekDepth - 1) * root.peek;
    }

    function release(n: var, at: int): void {
        Notifs.popups = Notifs.popups.filter((p, i) => p && p !== n && i !== at);
    }

    onExpandedChanged: root.relayout()
    Component.onCompleted: root.screen = root.focusedScreen

    WlrLayershell.namespace: "ecu-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors {
        top: true
        right: true
    }
    margins.top: Theme.barHeight + 8
    implicitWidth: root.cardWidth + 12
    implicitHeight: Math.max(1, root.fullHeight + 24)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {
        item: stack
    }

    Timer {
        id: collapse
        interval: 220
        onTriggered: root.expanded = false
    }

    Item {
        id: stack

        width: root.cardWidth
        height: Math.max(1, root.stackHeight)

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    collapse.stop();
                    root.expanded = true;
                } else {
                    collapse.restart();
                }
            }
        }

        Repeater {
            id: rep

            model: ScriptModel {
                values: Notifs.popups
            }

            onItemAdded: Qt.callLater(root.relayout)
            onItemRemoved: Qt.callLater(root.relayout)

            delegate: Item {
                id: slot

                required property var modelData
                required property int index

                property var ref: null
                property bool leaving: false
                property real enter: 0
                property real ty: 0
                property real th: card.naturalHeight
                property real tscale: 1
                property real tcontent: 1
                property real tshade: 0
                property real tvis: 1
                readonly property real naturalHeight: card.naturalHeight

                function leave(): void {
                    if (slot.leaving)
                        return;
                    card.freeze();
                    slot.leaving = true;
                    root.relayout();
                    out.start();
                }

                onNaturalHeightChanged: Qt.callLater(root.relayout)
                Component.onCompleted: {
                    slot.ref = slot.modelData;
                    slot.enter = 1;
                }

                z: slot.leaving ? 100 : -slot.index
                enabled: !slot.leaving
                width: root.cardWidth
                y: slot.ty
                height: slot.th
                scale: slot.tscale
                transformOrigin: Item.Bottom
                x: (1 - slot.enter) * 48
                opacity: slot.enter * slot.tvis

                Behavior on y {
                    NumberAnimation {
                        duration: 320
                        easing.type: Easing.OutQuint
                    }
                }
                Behavior on height {
                    NumberAnimation {
                        duration: 320
                        easing.type: Easing.OutQuint
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 320
                        easing.type: Easing.OutQuint
                    }
                }
                Behavior on tvis {
                    NumberAnimation {
                        duration: 200
                    }
                }
                Behavior on tcontent {
                    NumberAnimation {
                        duration: 200
                    }
                }
                Behavior on tshade {
                    NumberAnimation {
                        duration: 200
                    }
                }
                Behavior on enter {
                    enabled: !slot.leaving
                    NumberAnimation {
                        duration: 340
                        easing.type: Easing.OutQuint
                    }
                }

                SequentialAnimation {
                    id: out

                    NumberAnimation {
                        target: slot
                        property: "enter"
                        to: 0
                        duration: 220
                        easing.type: Easing.InCubic
                    }
                    ScriptAction {
                        script: root.release(slot.ref, slot.index)
                    }
                }

                NotifCard {
                    id: card

                    anchors.fill: parent
                    clip: true
                    notif: slot.modelData
                    lifetime: Notifs.timeout(slot.modelData)
                    visible: slot.index < root.maxVisible || slot.leaving
                    paused: root.expanded || slot.leaving
                    contentOpacity: slot.tcontent
                    shade: slot.tshade
                    onDismissed: slot.leave()
                    onExpired: slot.leave()
                }

                Connections {
                    target: slot.modelData

                    function onClosed(): void {
                        slot.leave();
                    }
                }
            }
        }

        Rectangle {
            visible: opacity > 0
            opacity: root.expanded && root.hiddenCount > 0 ? 1 : 0
            y: root.fullHeight - root.moreHeight
            anchors.horizontalCenter: parent.horizontalCenter
            implicitWidth: moreText.implicitWidth + 24
            implicitHeight: root.moreHeight
            radius: root.moreHeight / 2
            color: Theme.raised
            border.width: 1
            border.color: Theme.edge

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                }
            }
            Behavior on y {
                NumberAnimation {
                    duration: 320
                    easing.type: Easing.OutQuint
                }
            }

            BarText {
                id: moreText
                anchors.centerIn: parent
                text: `+${root.hiddenCount} bildirim daha`
                font.pixelSize: Theme.menuSize - 4
                weight: 560
                color: Theme.dim
            }
        }
    }
}
