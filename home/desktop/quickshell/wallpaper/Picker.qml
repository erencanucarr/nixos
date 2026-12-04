import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common

PanelWindow {
    id: root

    property var choices: [WallState.black]
    property int current: 0
    property real pos: current
    property bool ready: false
    property bool shown: false
    property bool leaving: false

    readonly property bool open: root.shown && !root.leaving
    readonly property string file: root.choices[root.current] ?? ""
    readonly property real cardW: Math.round(width * 0.44)
    readonly property real cardH: Math.round(cardW * height / Math.max(1, width))
    readonly property real stageY: Math.round(height * 0.41)

    function apply(): void {
        if (root.leaving)
            return;
        const name = root.choices[root.current];
        if (name)
            WallState.set(name);
        root.close();
    }

    function close(): void {
        if (root.leaving)
            return;
        root.leaving = true;
        closer.start();
    }

    function step(d: int): void {
        if (root.leaving)
            return;
        root.current = Math.max(0, Math.min(root.choices.length - 1, root.current + d));
    }

    function label(name: string): string {
        return name === WallState.black ? "Siyah" : name.replace(/\.[^.]*$/, "").replace(/[-_]+/g, " ");
    }

    function source(name: string): string {
        return name === WallState.black ? "" : `file://${WallState.dir}/${name}`;
    }

    screen: Quickshell.screens.find(s => s.name === Panels.wallsScreen) ?? Quickshell.screens[0]

    WlrLayershell.namespace: "ecu-walls"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    Behavior on pos {
        enabled: root.ready
        SpringAnimation {
            spring: 3.2
            damping: 0.36
            mass: 0.9
            epsilon: 0.0005
        }
    }

    onCurrentChanged: if (root.ready)
        caption.restart()

    Component.onCompleted: {
        keys.forceActiveFocus();
        root.shown = true;
    }

    Timer {
        id: closer

        interval: 200
        onTriggered: Panels.wallsOpen = false
    }

    FolderListModel {
        id: files

        folder: `file://${WallState.dir}`
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG", "*.WEBP"]
        showDirs: false
        onStatusChanged: if (status === FolderListModel.Ready)
            root.fill()
        onCountChanged: root.fill()
    }

    function fill(): void {
        const out = [WallState.black];
        for (let i = 0; i < files.count; i++)
            out.push(files.get(i, "fileName"));
        root.choices = out;
        root.current = Math.max(0, out.indexOf(WallState.current));
        Qt.callLater(() => root.ready = true);
    }

    Item {
        id: backdrop

        anchors.fill: parent
        opacity: root.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: root.leaving ? 200 : 320
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.ground
        }

        Item {
            id: blurSrc

            anchors.fill: parent
            visible: false

            Repeater {
                model: root.choices

                delegate: Image {
                    required property string modelData
                    required property int index

                    anchors.fill: parent
                    source: root.source(modelData)
                    sourceSize.width: 480
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: index === root.current ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 520
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: blurSrc
            blurEnabled: true
            blur: 1
            blurMax: 64
            blurMultiplier: 0.6
            saturation: -0.2
            brightness: -0.12
            scale: root.open ? 1.04 : 1.12

            Behavior on scale {
                NumberAnimation {
                    duration: 900
                    easing.type: Easing.OutExpo
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.alpha(Theme.ground, 0.8)
                }
                GradientStop {
                    position: 0.45
                    color: Qt.alpha(Theme.ground, 0.66)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Theme.ground, 0.92)
                }
            }
        }
    }

    MouseArea {
        property real travel: 0

        anchors.fill: parent
        onClicked: mouse => {
            if (mouse.y < stage.y || mouse.y > info.y + info.height)
                root.close();
        }
        onWheel: wheel => {
            travel += wheel.angleDelta.y || wheel.angleDelta.x;
            for (; travel >= 120; travel -= 120)
                root.step(-1);
            for (; travel <= -120; travel += 120)
                root.step(1);
        }
    }

    Item {
        id: keys

        focus: true

        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape)
                root.close();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
                root.apply();
            else if (e.key === Qt.Key_Left)
                root.step(-1);
            else if (e.key === Qt.Key_Right)
                root.step(1);
            else
                return;
            e.accepted = true;
        }
    }

    Item {
        id: stage

        width: parent.width
        height: root.cardH
        y: root.stageY - height / 2 + (root.open ? 0 : 26)
        opacity: root.open ? 1 : 0

        Behavior on y {
            NumberAnimation {
                duration: root.leaving ? 200 : 520
                easing.type: Easing.OutExpo
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: root.leaving ? 180 : 360
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            model: root.choices

            delegate: Card {}
        }
    }

    Column {
        id: info

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.stageY + root.cardH / 2 + 48 + (root.open ? 0 : 14)
        spacing: 0
        opacity: root.open ? 1 : 0

        Behavior on y {
            NumberAnimation {
                duration: root.leaving ? 200 : 620
                easing.type: Easing.OutExpo
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: root.leaving ? 160 : 420
                easing.type: Easing.OutCubic
            }
        }

        Item {
            id: title

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(name.implicitWidth, meta.implicitWidth)
            height: meta.height + 10 + name.implicitHeight

            ParallelAnimation {
                id: caption

                NumberAnimation {
                    target: title
                    property: "opacity"
                    from: 0.15
                    to: 1
                    duration: 300
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: shift
                    property: "y"
                    from: 8
                    to: 0
                    duration: 380
                    easing.type: Easing.OutExpo
                }
            }

            transform: Translate {
                id: shift
            }

            Row {
                id: meta

                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                height: 18

                Rectangle {
                    visible: root.file === WallState.current
                    anchors.verticalCenter: parent.verticalCenter
                    width: badge.implicitWidth + 14
                    height: 18
                    radius: 9
                    color: Theme.bright

                    BarText {
                        id: badge

                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 0.5
                        text: "ŞU AN"
                        font.pixelSize: 10
                        font.letterSpacing: 1.2
                        weight: 680
                        color: Theme.ground
                    }
                }

                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: `${root.current + 1} / ${root.choices.length}`
                    font.pixelSize: 10
                    font.letterSpacing: 1.4
                    weight: 600
                    color: Theme.dim
                }
            }

            BarText {
                id: name

                anchors.horizontalCenter: parent.horizontalCenter
                y: meta.height + 10
                text: root.label(root.file)
                font.pixelSize: 46
                font.letterSpacing: -1.8
                weight: 300
                color: Theme.bright
            }
        }

        Item {
            width: 1
            height: 22
        }

        Item {
            id: ticks

            readonly property real tw: 16
            readonly property real gap: 6

            anchors.horizontalCenter: parent.horizontalCenter
            width: root.choices.length * (tw + gap) - gap
            height: 2

            Repeater {
                model: root.choices.length

                delegate: Rectangle {
                    required property int index

                    x: index * (ticks.tw + ticks.gap)
                    width: ticks.tw
                    height: 2
                    radius: 1
                    color: Qt.alpha(Theme.bright, 0.16)
                }
            }

            Rectangle {
                x: root.pos * (ticks.tw + ticks.gap)
                width: ticks.tw
                height: 2
                radius: 1
                color: Theme.bright
            }
        }

        Item {
            width: 1
            height: 30
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 22

            Hint {
                caps: ["←", "→"]
                label: "gez"
            }
            Hint {
                caps: ["↵"]
                label: "uygula"
            }
            Hint {
                caps: ["esc"]
                label: "kapat"
            }
        }
    }

    component Card: Item {
        id: card

        required property string modelData
        required property int index

        readonly property real o: index - root.pos
        readonly property real a: Math.min(Math.abs(o), 1)
        readonly property real b: Math.max(Math.abs(o) - 1, 0)
        readonly property real side: o < 0 ? -1 : 1
        readonly property bool active: index === root.current
        property real spread: root.open ? 1 : 0.82

        width: root.cardW
        height: root.cardH
        x: (stage.width - width) / 2 + side * width * (0.58 * a + 0.24 * b) * spread
        z: 100 - Math.abs(o) * 10
        scale: (1 - 0.24 * a - 0.1 * b) * (hit.pressed ? 0.97 : 1)
        opacity: Math.max(0, 1 - Math.max(0, Math.abs(o) - 1.6) * 1.4)
        visible: opacity > 0

        Behavior on spread {
            NumberAnimation {
                duration: 620
                easing.type: Easing.OutExpo
            }
        }

        transform: Rotation {
            origin.x: card.width / 2
            origin.y: card.height / 2
            axis {
                x: 0
                y: 1
                z: 0
            }
            angle: -card.side * 24 * card.a
            distanceToPlane: 2600
        }

        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.55 - 0.25 * card.a
            shadowBlur: 1
            shadowVerticalOffset: 18
            shadowScale: 0.98
            autoPaddingEnabled: true
        }

        ClippingRectangle {
            anchors.fill: parent
            radius: 18
            color: "#000000"

            Image {
                anchors.fill: parent
                source: root.source(card.modelData)
                sourceSize.width: root.cardW
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.ground
                opacity: 0.6 * card.a + 0.25 * card.b
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 18
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Theme.bright, card.active ? 0.3 : 0.1)

            Behavior on border.color {
                ColorAnimation {
                    duration: 220
                }
            }
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: card.active ? root.apply() : root.current = card.index
        }
    }

    component Hint: Row {
        id: hint

        property var caps: []
        property string label: ""

        spacing: 8

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: hint.caps

                delegate: Item {
                    required property string modelData

                    width: Math.max(22, glyph.implicitWidth + 12)
                    height: 22

                    Rectangle {
                        anchors.fill: parent
                        anchors.topMargin: 1
                        radius: 5
                        color: Qt.alpha("#000000", 0.35)
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.bottomMargin: 1
                        radius: 5
                        color: Qt.alpha(Theme.bright, 0.07)
                        border.width: 1
                        border.color: Qt.alpha(Theme.bright, 0.13)

                        BarText {
                            id: glyph

                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: 11
                            weight: 560
                            color: Theme.text
                        }
                    }
                }
            }
        }

        BarText {
            anchors.verticalCenter: parent.verticalCenter
            text: hint.label
            font.pixelSize: 11
            font.letterSpacing: 0.2
            weight: 500
            color: Theme.dim
        }
    }
}
