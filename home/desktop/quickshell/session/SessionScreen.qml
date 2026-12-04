import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.common

PanelWindow {
    id: root

    required property var modelData

    readonly property var actions: [
        { glyph: Glyph.lock, name: "Kilitle", key: "L", detail: "Ekranı kilitle, oturum açık kalsın", cmd: ["loginctl", "lock-session"] },
        { glyph: Glyph.sleep, name: "Uyku", key: "U", detail: "Bilgisayarı askıya al", cmd: ["systemctl", "suspend"] },
        { glyph: Glyph.logout, name: "Oturumu kapat", key: "O", detail: "Hyprland oturumunu sonlandır", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"], danger: true },
        { glyph: Glyph.reboot, name: "Yeniden başlat", key: "R", detail: "Sistemi yeniden başlat", cmd: ["systemctl", "reboot"], confirm: true, danger: true },
        { glyph: Glyph.power, name: "Kapat", key: "P", detail: "Sistemi kapat", cmd: ["systemctl", "poweroff"], confirm: true, danger: true }
    ]

    readonly property int cardW: 164
    readonly property int cardH: 184
    readonly property int cardGap: 24
    readonly property bool open: root.shown && !root.leaving

    property bool main: false
    property bool shown: false
    property bool leaving: false
    property bool ready: false
    property int selected: 0
    property int armed: -1
    property real fuse: 0
    property real uptime: 0

    function press(i: int): void {
        const a = root.actions[i];
        root.selected = i;
        if (a.confirm && root.armed !== i) {
            root.armed = i;
            disarm.restart();
            fuseAnim.restart();
            return;
        }
        Panels.sessionOpen = false;
        Quickshell.execDetached(a.cmd);
    }

    function pick(i: int): void {
        if (root.selected === i)
            return;
        root.selected = i;
        root.armed = -1;
    }

    function close(): void {
        if (root.leaving)
            return;
        root.leaving = true;
        closer.start();
    }

    function since(seconds: real): string {
        const m = Math.floor(seconds / 60);
        const d = Math.floor(m / 1440);
        const h = Math.floor(m % 1440 / 60);
        if (d > 0)
            return `${d} gün ${h} sa`;
        if (h > 0)
            return `${h} sa ${m % 60} dk`;
        return `${m} dk`;
    }

    function upper(s: string): string {
        return s.replace(/i/g, "İ").replace(/ı/g, "I").toUpperCase();
    }

    screen: modelData
    visible: true

    WlrLayershell.namespace: "ecu-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.main ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    onArmedChanged: if (root.armed < 0)
        fuseAnim.stop()

    Component.onCompleted: {
        const f = Hyprland.focusedMonitor;
        root.main = f ? f.name === root.modelData.name : root.modelData === Quickshell.screens[0];
        if (root.main)
            keys.forceActiveFocus();
        root.shown = true;
        Qt.callLater(() => root.ready = true);
    }

    Timer {
        id: disarm
        interval: 4000
        onTriggered: root.armed = -1
    }

    Timer {
        id: closer
        interval: 180
        onTriggered: Panels.sessionOpen = false
    }

    NumberAnimation {
        id: fuseAnim
        target: root
        property: "fuse"
        from: 1
        to: 0
        duration: disarm.interval
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: root.uptime = Number(text().split(" ")[0]) || 0
    }

    FileView {
        id: hostFile
        path: "/proc/sys/kernel/hostname"
    }

    Rectangle {
        anchors.fill: parent
        opacity: root.open ? 1 : 0
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Theme.ground, 0.82)
            }
            GradientStop {
                position: 0.5
                color: Qt.alpha(Theme.ground, 0.74)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Theme.ground, 0.9)
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: root.leaving ? 180 : 300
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
            const n = root.actions.length;
            const letter = e.text.toUpperCase();
            const byKey = root.actions.findIndex(a => a.key === letter);
            if (e.key === Qt.Key_Escape) {
                root.close();
            } else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) {
                root.selected = (root.selected + 1) % n;
                root.armed = -1;
            } else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) {
                root.selected = (root.selected - 1 + n) % n;
                root.armed = -1;
            } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                root.press(root.selected);
            } else if (byKey >= 0) {
                root.press(byKey);
            } else
                return;
            e.accepted = true;
        }
    }

    Item {
        anchors.fill: parent
        visible: root.main

        Column {
            id: head

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.17) + (root.open ? 0 : -18)
            opacity: root.open ? 1 : 0
            spacing: 0

            Behavior on y {
                NumberAnimation {
                    duration: root.leaving ? 180 : 620
                    easing.type: Easing.OutExpo
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: root.leaving ? 160 : 420
                    easing.type: Easing.OutCubic
                }
            }

            BarText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.upper(Qt.locale("tr_TR").toString(clock.date, "dddd · d MMMM"))
                font.pixelSize: 11
                font.letterSpacing: 2.6
                weight: 620
                color: Theme.dim
            }

            BarText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.pixelSize: 124
                font.letterSpacing: -6
                weight: 250
                color: Theme.bright
            }

            Item {
                width: 1
                height: 6
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: who.implicitWidth + 20
                height: 28
                radius: 14
                color: Qt.alpha(Theme.bright, 0.05)
                border.width: 1
                border.color: Qt.alpha(Theme.bright, 0.08)

                Row {
                    id: who

                    anchors.centerIn: parent
                    spacing: 8

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        radius: 9
                        color: Theme.bright

                        BarText {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 0.5
                            text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase()
                            font.pixelSize: 10
                            weight: 700
                            color: Theme.ground
                        }
                    }

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${Quickshell.env("USER")}@${hostFile.text().trim()}`
                        font.pixelSize: 12
                        weight: 600
                        color: Theme.text
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 3
                        radius: 1.5
                        color: Theme.dim
                    }

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: `açık ${root.since(root.uptime)}`
                        font.pixelSize: 12
                        weight: 500
                        color: Theme.dim
                    }
                }
            }
        }

        Item {
            id: deck

            readonly property Item target: cards.count > 0 ? cards.itemAt(root.selected) : null
            readonly property bool targetDanger: deck.target ? deck.target.danger : false
            readonly property bool targetDown: deck.target ? deck.target.down : false

            width: root.actions.length * (root.cardW + root.cardGap) - root.cardGap
            height: root.cardH
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.55 - height / 2)

            Rectangle {
                id: ring

                x: (deck.target ? deck.target.x : 0) - 6
                y: -6
                width: root.cardW + 12
                height: root.cardH + 12
                radius: 28
                color: "transparent"
                border.width: 1.5
                border.color: Qt.alpha(deck.targetDanger ? Theme.hot : Theme.bright, 0.75)
                scale: deck.targetDown ? 0.97 : 1
                opacity: root.open && root.ready ? 1 : 0

                Behavior on x {
                    enabled: root.ready
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutExpo
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 110
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: 180
                    }
                }
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: root.leaving ? 0 : 380
                        }
                        NumberAnimation {
                            duration: root.leaving ? 140 : 280
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            Repeater {
                id: cards

                model: root.actions

                delegate: ActionCard {}
            }
        }

        Item {
            id: caption

            anchors.horizontalCenter: parent.horizontalCenter
            y: deck.y + deck.height + 34
            width: parent.width
            height: 20
            opacity: root.open ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: root.leaving ? 140 : 500
                    easing.type: Easing.OutCubic
                }
            }

            BarText {
                id: captionText

                readonly property var act: root.actions[root.selected]
                readonly property bool asking: root.armed === root.selected

                anchors.horizontalCenter: parent.horizontalCenter
                text: captionText.asking ? `Onaylamak için tekrar ${captionText.act.key} ya da ↵ · ${Math.max(1, Math.ceil(root.fuse * disarm.interval / 1000))}` : captionText.act.detail
                font.pixelSize: 13
                weight: 500
                color: captionText.asking ? Theme.hot : Theme.dim

                Behavior on color {
                    ColorAnimation {
                        duration: 160
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 56 + (root.open ? 0 : -12)
            spacing: 22
            opacity: root.open ? 0.95 : 0

            Behavior on anchors.bottomMargin {
                NumberAnimation {
                    duration: root.leaving ? 180 : 700
                    easing.type: Easing.OutExpo
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: root.leaving ? 140 : 600
                    easing.type: Easing.OutCubic
                }
            }

            Hint {
                caps: ["←", "→"]
                label: "seç"
            }
            Hint {
                caps: ["↵"]
                label: "onayla"
            }
            Hint {
                caps: ["esc"]
                label: "kapat"
            }
        }
    }

    component ActionCard: Item {
        id: card

        required property var modelData
        required property int index

        readonly property bool danger: modelData.danger === true
        readonly property bool lit: root.selected === index
        readonly property bool hot: root.armed === index
        readonly property bool down: hit.pressed
        readonly property color ink: card.danger ? Theme.hot : Theme.bright
        property real rise: root.open ? 0 : 1

        x: index * (root.cardW + root.cardGap)
        width: root.cardW
        height: root.cardH
        opacity: 1 - card.rise
        scale: card.down ? 0.97 : 1

        transform: Translate {
            y: card.rise * 28
        }

        Behavior on rise {
            SequentialAnimation {
                PauseAnimation {
                    duration: root.leaving ? 0 : 90 + card.index * 55
                }
                NumberAnimation {
                    duration: root.leaving ? 160 : 560
                    easing.type: Easing.OutExpo
                }
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 22
            color: card.hot ? Qt.alpha(Theme.hot, 0.16) : card.lit ? Qt.alpha(card.ink, card.danger ? 0.1 : 0.08) : Qt.alpha(Theme.bright, 0.035)
            border.width: 1
            border.color: card.lit ? Qt.alpha(card.ink, card.danger ? 0.22 : 0.12) : Qt.alpha(Theme.bright, 0.07)

            Behavior on color {
                ColorAnimation {
                    duration: 180
                }
            }
            Behavior on border.color {
                ColorAnimation {
                    duration: 180
                }
            }
        }

        Item {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 14
            width: 22
            height: 22

            Keycap {
                anchors.fill: parent
                cap: card.modelData.key
                strong: card.lit
                opacity: card.hot ? 0 : 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: 140
                    }
                }
            }

            Shape {
                anchors.centerIn: parent
                width: 30
                height: 30
                opacity: card.hot ? 1 : 0
                preferredRendererType: Shape.CurveRenderer

                Behavior on opacity {
                    NumberAnimation {
                        duration: 140
                    }
                }

                ShapePath {
                    strokeColor: Qt.alpha(Theme.hot, 0.2)
                    strokeWidth: 2
                    fillColor: "transparent"

                    PathAngleArc {
                        centerX: 15
                        centerY: 15
                        radiusX: 13
                        radiusY: 13
                        startAngle: 0
                        sweepAngle: 360
                    }
                }

                ShapePath {
                    strokeColor: Theme.hot
                    strokeWidth: 2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: 15
                        centerY: 15
                        radiusX: 13
                        radiusY: 13
                        startAngle: -90
                        sweepAngle: 360 * (card.hot ? root.fuse : 0)
                    }
                }

                BarText {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 0.5
                    text: Math.max(1, Math.ceil(root.fuse * disarm.interval / 1000))
                    font.pixelSize: 10
                    weight: 700
                    color: Theme.hot
                }
            }
        }

        Rectangle {
            id: well

            anchors.horizontalCenter: parent.horizontalCenter
            y: 40 + (card.lit && !card.down ? -3 : 0)
            width: 60
            height: 60
            radius: 18
            color: card.hot ? Theme.hot : card.lit ? (card.danger ? Qt.alpha(Theme.hot, 0.18) : Theme.bright) : Qt.alpha(Theme.bright, 0.06)
            border.width: 1
            border.color: card.lit ? Qt.alpha(card.ink, card.danger ? 0.36 : 0) : Qt.alpha(Theme.bright, 0.06)

            Behavior on y {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 180
                }
            }

            BarText {
                anchors.centerIn: parent
                text: card.modelData.glyph
                font.pixelSize: 26
                color: card.hot ? Theme.ground : card.lit ? (card.danger ? Theme.hot : Theme.ground) : Theme.text

                Behavior on color {
                    ColorAnimation {
                        duration: 180
                    }
                }
            }
        }

        BarText {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 30
            text: card.hot ? "Tekrar bas" : card.modelData.name
            font.pixelSize: 15
            font.letterSpacing: -0.2
            weight: card.lit ? 600 : 500
            color: card.hot ? Theme.hot : card.lit ? card.ink : Theme.text

            Behavior on color {
                ColorAnimation {
                    duration: 180
                }
            }
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.pick(card.index)
            onClicked: root.press(card.index)
        }
    }

    component Keycap: Item {
        id: keycap

        property string cap: ""
        property bool strong: false

        implicitWidth: Math.max(22, capText.implicitWidth + 12)
        implicitHeight: 22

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
            color: Qt.alpha(Theme.bright, keycap.strong ? 0.12 : 0.07)
            border.width: 1
            border.color: Qt.alpha(Theme.bright, keycap.strong ? 0.22 : 0.13)

            BarText {
                id: capText

                anchors.centerIn: parent
                text: keycap.cap
                font.pixelSize: 11
                weight: 560
                color: keycap.strong ? Theme.bright : Theme.text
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

                delegate: Keycap {
                    required property string modelData

                    width: implicitWidth
                    height: implicitHeight
                    cap: modelData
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
