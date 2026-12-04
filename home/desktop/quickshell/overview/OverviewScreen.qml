import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common

PanelWindow {
    id: root

    required property var modelData

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === root.modelData.name) ?? null
    readonly property int base: Math.floor(((monitor?.activeWorkspace?.id ?? 1) - 1) / 5) * 5 + 1
    readonly property var workspaceIds: [0, 1, 2, 3, 4].map(i => root.base + i)

    property int shownId: 1
    property bool keyboard: false
    property int selected: -1
    property int dropId: -1
    property bool dragging: false
    property bool leaving: false

    readonly property bool open: root.shown && !root.leaving
    readonly property int titleHeight: 40

    readonly property var windows: Hyprland.toplevels.values.filter(t => t.workspace?.id === root.shownId && t.lastIpcObject?.size).sort((a, b) => (a.lastIpcObject.at[1] - b.lastIpcObject.at[1]) || (a.lastIpcObject.at[0] - b.lastIpcObject.at[0]))
    readonly property var rects: arrange(windows, stage.width, stage.height)

    function arrange(wins: var, W: real, H: real): var {
        const n = wins.length;
        if (n === 0 || W <= 0 || H <= 0)
            return [];
        const gap = 40;
        const title = root.titleHeight;
        let best = null;
        for (let cols = 1; cols <= n; cols++) {
            const rows = Math.ceil(n / cols);
            const cw = (W - gap * (cols - 1)) / cols;
            const ch = (H - gap * (rows - 1)) / rows - title;
            if (cw <= 0 || ch <= 0)
                continue;
            let area = 0;
            const sizes = wins.map(w => {
                const [ww, wh] = w.lastIpcObject.size;
                const s = Math.min(cw / ww, ch / wh, 0.85);
                area += ww * s * wh * s;
                return [ww * s, wh * s];
            });
            if (!best || area > best.area)
                best = {
                    cols,
                    rows,
                    sizes,
                    area
                };
        }
        if (!best)
            return [];
        const out = [];
        const rowHeights = [];
        for (let r = 0; r < best.rows; r++)
            rowHeights.push(Math.max(...best.sizes.slice(r * best.cols, (r + 1) * best.cols).map(s => s[1])));
        const total = rowHeights.reduce((a, h) => a + h + title, 0) + gap * (best.rows - 1);
        let y = (H - total) / 2;
        for (let r = 0; r < best.rows; r++) {
            const row = best.sizes.slice(r * best.cols, (r + 1) * best.cols);
            const rowWidth = row.reduce((a, s) => a + s[0], 0) + gap * (row.length - 1);
            let x = (W - rowWidth) / 2;
            for (const [w, h] of row) {
                out.push({
                    x,
                    y: y + (rowHeights[r] - h) / 2,
                    w,
                    h: h + title
                });
                x += w + gap;
            }
            y += rowHeights[r] + title + gap;
        }
        return out;
    }

    function dispatch(cmd: string): void {
        Hyprland.dispatch(cmd);
        refresh.restart();
    }

    function show(id: int): void {
        root.shownId = id;
        root.selected = -1;
        root.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
    }

    function close(): void {
        if (root.leaving)
            return;
        root.leaving = true;
        closer.start();
    }

    function activate(t: var): void {
        if (!t)
            return;
        Panels.overviewOpen = false;
        Windows.focus(t);
    }

    function closeWindow(t: var): void {
        if (!t)
            return;
        root.dispatch(`hl.dsp.window.close({ window = "address:0x${t.address}" })`);
    }

    function cardAt(p: point): int {
        for (let i = 0; i < cards.count; i++) {
            const c = cards.itemAt(i);
            const q = c.mapFromItem(null, p.x, p.y);
            if (q.x >= 0 && q.y >= 0 && q.x <= c.width && q.y <= c.height)
                return c.workspaceId;
        }
        return -1;
    }

    function moveWindow(t: var, id: int): void {
        if (!t || id < 0 || id === t.workspace?.id)
            return;
        root.dispatch(`hl.dsp.window.move({ workspace = ${id}, window = "address:0x${t.address}", follow = false })`);
    }

    screen: modelData

    WlrLayershell.namespace: "ecu-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.keyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    property bool shown: false

    onWindowsChanged: {
        if (root.selected >= root.windows.length)
            root.selected = root.windows.length - 1;
    }

    Component.onCompleted: {
        root.shownId = root.monitor?.activeWorkspace?.id ?? root.base;
        root.keyboard = root.monitor?.focused ?? false;
        root.selected = -1;
        if (root.keyboard)
            keys.forceActiveFocus();
        root.shown = true;
    }

    Timer {
        id: refresh
        interval: 120
        onTriggered: Hyprland.refreshToplevels()
    }

    Timer {
        id: closer

        interval: 180
        onTriggered: Panels.overviewOpen = false
    }

    Rectangle {
        anchors.fill: parent
        opacity: root.open ? 1 : 0
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Theme.ground, 0.9)
            }
            GradientStop {
                position: 0.4
                color: Qt.alpha(Theme.ground, 0.86)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Theme.ground, 0.95)
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: root.leaving ? 180 : 280
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: e => {
            const n = root.windows.length;
            if (e.key === Qt.Key_Escape) {
                root.close();
            } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                if (n > 0)
                    root.activate(root.windows[Math.max(0, root.selected)]);
            } else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down || e.key === Qt.Key_Tab) {
                if (n > 0)
                    root.selected = (root.selected + 1) % n;
            } else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) {
                if (n > 0)
                    root.selected = (root.selected - 1 + n) % n;
            } else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_5) {
                root.show(root.base + e.key - Qt.Key_1);
            } else
                return;
            e.accepted = true;
        }
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.985

        property real travel: 0

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => {
                content.travel += e.angleDelta.y || e.angleDelta.x;
                if (Math.abs(content.travel) < 120)
                    return;
                const step = content.travel > 0 ? -1 : 1;
                content.travel = 0;
                const i = root.workspaceIds.indexOf(root.shownId);
                root.show(root.workspaceIds[((i < 0 ? 0 : i + step) + 5) % 5]);
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: root.leaving ? 160 : 240
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: root.leaving ? 180 : 320
                easing.type: Easing.OutExpo
            }
        }

        Rectangle {
            id: deck

            anchors {
                top: parent.top
                topMargin: 44
                horizontalCenter: parent.horizontalCenter
            }
            width: strip.width + 10
            height: strip.height + 10
            radius: height / 2
            color: Qt.alpha(Theme.bright, 0.035)
            border.width: 1
            border.color: Qt.alpha(Theme.bright, 0.09)

            Rectangle {
                id: glow

                readonly property var slot: cards.count > 0 ? cards.itemAt(root.workspaceIds.indexOf(root.shownId)) : null
                readonly property real tx: glow.slot?.x ?? 0
                readonly property real tw: glow.slot?.width ?? 0
                property bool ready: false

                x: 5 + tx
                y: 5
                width: tw
                height: strip.height
                radius: height / 2
                color: Theme.bright
                opacity: root.workspaceIds.includes(root.shownId) && tw > 0 ? 1 : 0

                Behavior on x {
                    enabled: glow.ready
                    NumberAnimation {
                        duration: 320
                        easing.type: Easing.OutExpo
                    }
                }
                Behavior on width {
                    enabled: glow.ready
                    NumberAnimation {
                        duration: 320
                        easing.type: Easing.OutExpo
                    }
                }

                Timer {
                    running: true
                    interval: 50
                    onTriggered: glow.ready = true
                }
            }

            Row {
                id: strip

                x: 5
                y: 5
                spacing: 2

                Repeater {
                    id: cards

                    model: root.workspaceIds

                    delegate: WorkspaceCard {
                        id: slot

                        required property int modelData
                        required property int index

                        workspaceId: modelData
                        monitor: root.monitor
                        order: index
                        shown: root.shownId === modelData
                        current: root.monitor?.activeWorkspace?.id === modelData
                        dropTarget: root.dropId === modelData
                        onClicked: root.show(modelData)
                    }
                }
            }
        }

        Item {
            id: stage

            anchors {
                top: deck.bottom
                bottom: hints.top
                left: parent.left
                right: parent.right
                topMargin: 48
                bottomMargin: 40
                leftMargin: 88
                rightMargin: 88
            }

            Rectangle {
                id: glide

                readonly property var r: root.rects[Math.max(0, root.selected)] ?? null
                readonly property bool live: root.selected >= 0 && r !== null && !root.dragging

                x: (r?.x ?? 0) - 10
                y: (r?.y ?? 0) - 10
                width: (r?.w ?? 0) + 20
                height: (r?.h ?? 0) + 10
                radius: 22
                color: Qt.alpha(Theme.bright, 0.055)
                border.width: 1
                border.color: Qt.alpha(Theme.bright, 0.1)
                opacity: live ? 1 : 0

                Behavior on x {
                    enabled: glide.opacity > 0
                    NumberAnimation {
                        duration: 300
                        easing.type: Easing.OutExpo
                    }
                }
                Behavior on y {
                    enabled: glide.opacity > 0
                    NumberAnimation {
                        duration: 300
                        easing.type: Easing.OutExpo
                    }
                }
                Behavior on width {
                    enabled: glide.opacity > 0
                    NumberAnimation {
                        duration: 300
                        easing.type: Easing.OutExpo
                    }
                }
                Behavior on height {
                    enabled: glide.opacity > 0
                    NumberAnimation {
                        duration: 300
                        easing.type: Easing.OutExpo
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Repeater {
                model: root.windows

                delegate: WindowTile {
                    required property var modelData
                    required property int index

                    readonly property var rect: root.rects[index] ?? {
                        x: 0,
                        y: 0,
                        w: 0,
                        h: 0
                    }

                    toplevel: modelData
                    order: index
                    titleHeight: root.titleHeight
                    x: rect.x
                    y: rect.y
                    width: rect.w
                    height: rect.h
                    selected: root.selected === index

                    onHoveredChanged: if (hovered && !root.dragging)
                        root.selected = index
                    onDraggingChanged: root.dragging = dragging
                    onActivated: root.activate(modelData)
                    onCloseRequested: root.closeWindow(modelData)
                    onDragMoved: at => root.dropId = root.cardAt(at)
                    onDropped: at => {
                        root.dropId = -1;
                        root.moveWindow(modelData, root.cardAt(at));
                    }
                }
            }

            Column {
                id: empty

                property real enter: 0

                visible: root.windows.length === 0
                anchors.centerIn: parent
                anchors.verticalCenterOffset: (1 - enter) * 12
                opacity: enter
                spacing: 14

                onVisibleChanged: if (visible)
                    emptyIn.restart()
                Component.onCompleted: if (visible)
                    emptyIn.restart()

                NumberAnimation {
                    id: emptyIn

                    target: empty
                    property: "enter"
                    from: 0
                    to: 1
                    duration: 420
                    easing.type: Easing.OutExpo
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 132
                    height: 82
                    radius: 14
                    color: Qt.alpha(Theme.bright, 0.025)
                    border.width: 1
                    border.color: Qt.alpha(Theme.bright, 0.1)

                    BarText {
                        anchors.centerIn: parent
                        text: root.shownId
                        font.pixelSize: 40
                        font.letterSpacing: -1.6
                        weight: 300
                        color: Qt.alpha(Theme.bright, 0.5)
                    }
                }

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Boş çalışma alanı"
                    font.pixelSize: 22
                    font.letterSpacing: -0.6
                    weight: 350
                    color: Theme.bright
                }

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "BU ALANDA PENCERE YOK"
                    font.pixelSize: 10
                    font.letterSpacing: 1.4
                    weight: 600
                    color: Theme.dim
                }
            }
        }

        Row {
            id: hints

            anchors {
                bottom: parent.bottom
                bottomMargin: 36
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 22

            Hint {
                caps: ["←", "→"]
                label: "gez"
            }
            Hint {
                caps: ["↵"]
                label: "odakla"
            }
            Hint {
                caps: ["1–5"]
                label: "alan"
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 14
                color: Qt.alpha(Theme.bright, 0.12)
            }
            Hint {
                caps: ["sürükle"]
                label: "taşı"
            }
            Hint {
                caps: ["orta tık"]
                label: "pencereyi kapat"
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 14
                color: Qt.alpha(Theme.bright, 0.12)
            }
            Hint {
                caps: ["esc"]
                label: "kapat"
            }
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
