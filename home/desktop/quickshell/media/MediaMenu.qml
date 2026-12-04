import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property int inner: 380 - 2 * 14

    required property var player

    signal picked(string id)

    readonly property var players: Mpris.players.values
    readonly property bool ownLength: (root.player?.lengthSupported ?? false) && root.player.length > 0
    readonly property string url: root.ownLength ? "" : root.player?.metadata?.["xesam:url"] ?? ""
    readonly property real length: root.ownLength ? root.player.length : Math.max(0, Lengths.lengthOf(root.url))
    readonly property bool hasLength: root.length > 0
    readonly property real position: Math.min(Positions.get(root.player), root.length > 0 ? root.length : Infinity)
    readonly property bool canSeek: root.player?.canSeek ?? false
    readonly property bool canPrev: root.player?.canGoPrevious ?? false
    readonly property bool canNext: root.player?.canGoNext ?? false
    readonly property bool playing: root.player?.isPlaying ?? false
    readonly property string art: root.player?.trackArtUrl ?? ""

    readonly property var stream: {
        const p = root.player;
        if (!p)
            return null;
        const keys = [p.desktopEntry, p.identity, (p.identity ?? "").split(" ").pop()].filter(k => !!k).map(k => k.toLowerCase());
        return Pipewire.nodes.values.find(n => {
            if (!n.isStream || n.type !== PwNodeType.AudioOutStream || !n.audio)
                return false;
            const props = n.properties;
            const names = [props["application.name"], props["application.process.binary"], props["application.id"]].filter(k => !!k).map(k => k.toLowerCase());
            return names.some(a => keys.some(k => a === k || a.includes(k) || k.includes(a)));
        }) ?? null;
    }
    readonly property bool streamVolume: !!root.stream?.audio
    readonly property real volume: root.player?.volumeSupported ? root.player.volume : root.stream?.audio?.volume ?? 0
    readonly property bool hasVolume: (root.player?.volumeSupported ?? false) || root.streamVolume

    function setVolume(v: real): void {
        if (root.player?.volumeSupported)
            root.player.volume = v;
        else if (root.stream?.audio) {
            root.stream.audio.muted = false;
            root.stream.audio.volume = v;
        }
    }

    function mmss(t: real): string {
        const s = Math.max(0, Math.floor(t));
        return s >= 3600 ? `${Math.floor(s / 3600)}:${String(Math.floor(s / 60) % 60).padStart(2, "0")}:${String(s % 60).padStart(2, "0")}` : `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }

    function goToWindow(): void {
        const p = root.player;
        if (!p)
            return;
        const keys = [p.desktopEntry, (p.identity ?? "").split(" ").pop()].filter(k => !!k).map(k => k.toLowerCase());
        const win = Windows.forKeys(keys);
        if (win)
            Windows.focus(win);
        else if (p.canRaise)
            p.raise();
        Panels.popup = "";
    }

    function seekTo(fraction: real): void {
        if (!root.canSeek)
            return;
        Positions.seek(root.player, fraction * root.length);
        if (root.player.positionSupported)
            root.player.position = fraction * root.length;
        else
            root.player.seek(fraction * root.length - root.position);
    }

    function skip(by: real): void {
        Positions.seek(root.player, root.position + by);
        root.player.seek(by);
    }

    contentWidth: 380
    contentHeight: main.implicitHeight + 28

    Behavior on contentHeight {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    onUrlChanged: Lengths.request(root.url)

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        Lengths.request(root.url);
        Positions.watchers++;
    }
    Component.onDestruction: Positions.watchers--

    PwObjectTracker {
        objects: root.stream ? [root.stream] : []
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

            Switcher {
                visible: root.players.length > 1
                options: root.players
                index: root.players.findIndex(p => p.dbusName === root.player?.dbusName)
                onPicked: p => root.picked(p.dbusName)
            }

            ClippingRectangle {
                id: hero

                Layout.fillWidth: true
                implicitHeight: heroCol.implicitHeight + 28
                radius: 14
                color: Qt.alpha(Theme.ground, 0.45)
                border.width: 1
                border.color: Theme.edge

                Image {
                    id: backdrop
                    anchors.fill: parent
                    anchors.margins: -48
                    source: root.art
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(96, 96)
                    asynchronous: true
                    visible: false
                }

                MultiEffect {
                    anchors.fill: backdrop
                    source: backdrop
                    blurEnabled: true
                    blur: 1
                    blurMax: 64
                    saturation: 0.15
                    brightness: -0.08
                    opacity: backdrop.status === Image.Ready ? 0.6 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 400
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Qt.alpha(Theme.ground, 0.2)
                        }
                        GradientStop {
                            position: 0.55
                            color: Qt.alpha(Theme.ground, 0.5)
                        }
                        GradientStop {
                            position: 1
                            color: Qt.alpha(Theme.ground, 0.78)
                        }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: hero.radius
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.edge
                }

                ColumnLayout {
                    id: heroCol

                    x: 14
                    y: 14
                    width: hero.width - 28
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        Rectangle {
                            implicitWidth: 92
                            implicitHeight: 92
                            radius: 11
                            color: Qt.alpha(Theme.ground, 0.5)
                            border.width: 1
                            border.color: Qt.alpha(Theme.bright, 0.08)

                            BarText {
                                anchors.centerIn: parent
                                opacity: cover.status === Image.Ready ? 0 : 1
                                text: String.fromCodePoint(0xF075A)
                                font.pixelSize: 34
                                color: Theme.rule

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 220
                                    }
                                }
                            }

                            ClippingRectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: "transparent"
                                opacity: cover.status === Image.Ready ? 1 : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 260
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Image {
                                    id: cover
                                    anchors.fill: parent
                                    source: root.art
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize: Qt.size(184, 184)
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: "transparent"
                                border.width: 1
                                border.color: Qt.alpha(Theme.bright, 0.1)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 3

                            Row {
                                Layout.bottomMargin: 3
                                spacing: 6

                                Bars {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: root.playing
                                    running: root.playing && root.visible
                                    tone: root.playing ? Theme.green : Theme.dim
                                }

                                BarText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: [root.player?.identity ?? "", root.playing ? "" : "duraklatıldı"].filter(s => s).join("  ·  ")
                                    font.pixelSize: root.fs - 5
                                    weight: 620
                                    color: Theme.dim
                                }
                            }

                            Marquee {
                                text: root.player?.trackTitle || "Bilinmeyen parça"
                                size: root.fs + 2
                                weight: 640
                                tone: Theme.bright
                            }

                            BarText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: root.player?.trackArtist ?? ""
                                elide: Text.ElideRight
                                font.pixelSize: root.fs - 1
                                weight: 540
                                color: Theme.text
                            }

                            BarText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: root.player?.trackAlbum ?? ""
                                elide: Text.ElideRight
                                font.pixelSize: root.fs - 3
                                weight: 520
                                color: Theme.dim
                            }
                        }
                    }

                    Fader {
                        Layout.topMargin: 14
                        visible: root.hasLength
                        value: root.length > 0 ? root.position / root.length : 0
                        flowing: root.playing
                        interactive: root.canSeek
                        onMoved: fraction => root.seekTo(fraction)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: root.hasLength ? 0 : 14

                        BarText {
                            text: root.mmss(root.position)
                            font.pixelSize: root.fs - 4
                            weight: 580
                            color: Theme.text
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        BarText {
                            text: root.hasLength ? `-${root.mmss(root.length - root.position)}` : "süre bilinmiyor"
                            font.pixelSize: root.fs - 4
                            weight: 560
                            color: Theme.dim
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 8
                        spacing: 6

                        Control {
                            visible: root.player?.shuffleSupported ?? false
                            glyph: String.fromCodePoint(0xF049D)
                            on: root.player?.shuffle ?? false
                            onActivated: root.player.shuffle = !root.player.shuffle
                        }

                        Control {
                            visible: root.canPrev
                            glyph: String.fromCodePoint(0xF04AE)
                            size: root.fs + 8
                            onActivated: root.player.previous()
                        }

                        Control {
                            visible: root.canSeek
                            glyph: String.fromCodePoint(0xF045F)
                            hint: "10"
                            onActivated: root.skip(-10)
                        }

                        Rectangle {
                            id: playBtn

                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                            implicitWidth: 52
                            implicitHeight: 52
                            radius: 26
                            enabled: root.player?.canTogglePlaying ?? false
                            opacity: enabled ? 1 : 0.35
                            color: playMa.containsMouse ? "#ffffff" : Theme.bright
                            scale: playMa.pressed ? 0.9 : playMa.containsMouse ? 1.05 : 1

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                            Behavior on scale {
                                NumberAnimation {
                                    duration: 180
                                    easing.type: Easing.OutBack
                                }
                            }

                            BarText {
                                anchors.centerIn: parent
                                text: Glyph.pause
                                font.pixelSize: root.fs + 10
                                color: Theme.ground
                                opacity: root.playing ? 1 : 0
                                scale: root.playing ? 1 : 0.6
                                rotation: root.playing ? 0 : -90

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 180
                                    }
                                }
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: 220
                                        easing.type: Easing.OutBack
                                    }
                                }
                                Behavior on rotation {
                                    NumberAnimation {
                                        duration: 220
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            BarText {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: 2
                                text: Glyph.play
                                font.pixelSize: root.fs + 12
                                color: Theme.ground
                                opacity: root.playing ? 0 : 1
                                scale: root.playing ? 0.6 : 1
                                rotation: root.playing ? 90 : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 180
                                    }
                                }
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: 220
                                        easing.type: Easing.OutBack
                                    }
                                }
                                Behavior on rotation {
                                    NumberAnimation {
                                        duration: 220
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            MouseArea {
                                id: playMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.player.togglePlaying()
                            }
                        }

                        Control {
                            visible: root.canSeek
                            glyph: String.fromCodePoint(0xF0211)
                            hint: "10"
                            onActivated: root.skip(10)
                        }

                        Control {
                            visible: root.canNext
                            glyph: String.fromCodePoint(0xF04AD)
                            size: root.fs + 8
                            onActivated: root.player.next()
                        }

                        Control {
                            visible: root.player?.loopSupported ?? false
                            glyph: String.fromCodePoint(root.player?.loopState === MprisLoopState.Track ? 0xF0458 : 0xF0456)
                            on: (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
                            onActivated: root.player.loopState = root.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : root.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                        }
                    }
                }
            }

            Group {
                visible: root.hasVolume

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 48

                    Rectangle {
                        id: muteBtn

                        readonly property bool silent: root.volume <= 0.001

                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: 34
                        radius: 10
                        color: muteBtn.silent ? Qt.alpha(Theme.hot, muteMa.containsMouse ? 0.22 : 0.14) : muteMa.containsMouse ? Theme.selRaised : Theme.hoverRaised
                        border.width: 1
                        border.color: muteBtn.silent ? Qt.alpha(Theme.hot, 0.4) : Theme.edge
                        scale: muteMa.pressed ? 0.92 : 1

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
                            text: muteBtn.silent ? Glyph.volOff : root.volume > 0.66 ? Glyph.volHigh : root.volume > 0.33 ? Glyph.volMid : Glyph.volLow
                            font.pixelSize: root.fs + 2
                            color: muteBtn.silent ? Theme.hot : Theme.bright
                        }

                        MouseArea {
                            id: muteMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setVolume(root.volume > 0 ? 0 : 1)
                        }
                    }

                    Fader {
                        id: volFader
                        anchors.left: muteBtn.right
                        anchors.leftMargin: 12
                        anchors.right: volPct.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        value: root.volume
                        wheel: true
                        onMoved: fraction => root.setVolume(fraction)
                    }

                    BarText {
                        id: volPct
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        horizontalAlignment: Text.AlignRight
                        text: `${Math.round(volFader.shown * 100)}%`
                        font.pixelSize: root.fs - 2
                        weight: 560
                        color: Theme.text
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 10

                BarText {
                    Layout.fillWidth: true
                    text: !root.canNext && root.canSeek ? "Bu oynatıcı sonraki parçayı desteklemiyor; 10 sn sarabilirsin" : ""
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 4
                    weight: 520
                    color: Theme.dim
                }

                Item {
                    implicitWidth: goRow.implicitWidth
                    implicitHeight: goRow.implicitHeight

                    Row {
                        id: goRow
                        spacing: 4

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Pencereye git"
                            font.pixelSize: root.fs - 3
                            weight: 650
                            color: goMa.containsMouse ? Theme.bright : Theme.text

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Glyph.chevronRight
                            font.pixelSize: root.fs - 2
                            color: goMa.containsMouse ? Theme.bright : Theme.text
                            x: goMa.containsMouse ? 2 : 0

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: goMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goToWindow()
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

    component Bars: Row {
        id: bars

        property bool running: false
        property color tone: Theme.text

        spacing: 2
        height: 10

        Repeater {
            model: [[0.9, 0.35, 420], [0.45, 1, 360], [0.75, 0.4, 500]]

            delegate: Rectangle {
                id: bar

                required property var modelData

                anchors.bottom: parent.bottom
                width: 2
                radius: 1
                height: 3
                color: bars.tone

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                SequentialAnimation on height {
                    running: bars.running
                    loops: Animation.Infinite
                    onRunningChanged: if (!running)
                        bar.height = 3
                    NumberAnimation {
                        to: 10 * bar.modelData[0]
                        duration: bar.modelData[2]
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 10 * bar.modelData[1]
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

    component Marquee: Item {
        id: mq

        property string text
        property int size: root.fs
        property int weight: 600
        property color tone: Theme.text

        readonly property real overflow: Math.max(0, mqText.implicitWidth - mq.width)
        readonly property bool rolling: mq.overflow > 0

        Layout.fillWidth: true
        implicitHeight: mqText.implicitHeight

        onTextChanged: {
            mqText.x = 0;
            if (scroll.running)
                scroll.restart();
        }

        Item {
            id: strip
            anchors.fill: parent
            clip: true
            visible: !mq.rolling
            layer.enabled: mq.rolling

            BarText {
                id: mqText
                text: mq.text
                font.pixelSize: mq.size
                weight: mq.weight
                color: mq.tone
            }
        }

        Item {
            id: fade
            anchors.fill: parent
            visible: false
            layer.enabled: mq.rolling

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: mqText.x < -1 ? "#00ffffff" : "#ffffffff"
                    }
                    GradientStop {
                        position: 20 / Math.max(40, mq.width)
                        color: "#ffffffff"
                    }
                    GradientStop {
                        position: 1 - 28 / Math.max(56, mq.width)
                        color: "#ffffffff"
                    }
                    GradientStop {
                        position: 1
                        color: mqText.x > -mq.overflow + 1 ? "#00ffffff" : "#ffffffff"
                    }
                }
            }
        }

        MultiEffect {
            anchors.fill: strip
            visible: mq.rolling
            source: strip
            maskEnabled: true
            maskSource: fade
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        SequentialAnimation {
            id: scroll
            running: mq.rolling && root.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running)
                mqText.x = 0
            PauseAnimation {
                duration: 2400
            }
            NumberAnimation {
                target: mqText
                property: "x"
                to: -mq.overflow
                duration: Math.max(1200, mq.overflow * 32)
                easing.type: Easing.InOutSine
            }
            PauseAnimation {
                duration: 1800
            }
            NumberAnimation {
                target: mqText
                property: "x"
                to: 0
                duration: 600
                easing.type: Easing.OutCubic
            }
        }
    }

    component Control: Rectangle {
        id: ctl

        property string glyph
        property bool on: false
        property string hint: ""
        property int size: root.fs + 4

        signal activated

        implicitWidth: 38
        implicitHeight: 38
        radius: 19
        color: ctl.on ? Qt.alpha(root.accent, ctlMa.containsMouse ? 0.2 : 0.14) : ctlMa.containsMouse ? Qt.alpha(Theme.bright, 0.1) : "transparent"
        opacity: ctl.enabled ? 1 : 0.3
        scale: ctlMa.pressed ? 0.88 : 1

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutBack
            }
        }

        BarText {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: ctl.hint || ctl.on ? -3 : 0
            text: ctl.glyph
            font.pixelSize: ctl.size
            color: ctl.on ? root.accent : ctlMa.containsMouse ? Theme.bright : Theme.text

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            width: 4
            height: 4
            radius: 2
            color: root.accent
            opacity: ctl.on ? 1 : 0
            scale: ctl.on ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutBack
                }
            }
        }

        BarText {
            visible: ctl.hint !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            text: ctl.hint
            font.pixelSize: root.fs - 7
            weight: 680
            color: Theme.dim
        }

        MouseArea {
            id: ctlMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ctl.activated()
        }
    }

    component Fader: Item {
        id: fd

        property real value: 0
        property bool flowing: false
        property bool interactive: true
        property bool wheel: false
        signal moved(real fraction)

        readonly property bool dragging: fdMa.pressed
        readonly property bool active: fd.interactive && (fdMa.containsMouse || fdMa.pressed)
        property real shown: Math.max(0, Math.min(1, fd.value))
        readonly property real cx: 8 + (fd.width - 16) * fd.shown

        function report(f: real): void {
            fd.moved(Math.max(0, Math.min(1, f)));
        }

        Behavior on shown {
            enabled: !fd.dragging
            NumberAnimation {
                duration: fd.flowing ? 1000 : 220
                easing.type: fd.flowing ? Easing.Linear : Easing.OutCubic
            }
        }

        Layout.fillWidth: true
        implicitHeight: 24

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: fd.active ? 8 : 6
            radius: height / 2
            color: Qt.alpha(Theme.bright, 0.1)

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
                color: fd.active ? Theme.bright : Theme.text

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
            width: fd.active ? 28 : 16
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.bright, 0.1)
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
            width: !fd.interactive ? 0 : fd.active ? 18 : 14
            height: width
            radius: width / 2
            color: Theme.bright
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
            enabled: fd.interactive
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: e => fd.report((e.x - 8) / (fd.width - 16))
            onPositionChanged: e => {
                if (pressed)
                    fd.report((e.x - 8) / (fd.width - 16));
            }
            onWheel: e => {
                if (fd.wheel)
                    fd.report(fd.value + (e.angleDelta.y > 0 ? 0.05 : -0.05));
                else
                    e.accepted = false;
            }
        }
    }

    component Switcher: Rectangle {
        id: seg

        required property var options
        property int index: -1
        signal picked(var option)

        Layout.fillWidth: true
        implicitHeight: 34
        radius: 10
        color: Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: Theme.edge

        readonly property real cell: (width - 6) / Math.max(1, options.length)

        Rectangle {
            visible: seg.index >= 0
            x: 3 + seg.index * seg.cell
            y: 3
            width: seg.cell
            height: seg.height - 6
            radius: 8
            color: Theme.selRaised
            border.width: 1
            border.color: Qt.alpha(Theme.bright, 0.1)

            Behavior on x {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutBack
                    easing.overshoot: 0.6
                }
            }
        }

        Row {
            anchors.fill: parent
            anchors.margins: 3

            Repeater {
                model: seg.options

                delegate: Item {
                    id: opt

                    required property var modelData
                    required property int index
                    readonly property bool on: seg.index === opt.index

                    width: seg.cell
                    height: parent.height

                    Row {
                        anchors.centerIn: parent
                        spacing: 7

                        Bars {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: opt.modelData.isPlaying
                            running: opt.modelData.isPlaying && root.visible
                            tone: opt.on ? Theme.green : Theme.dim
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, opt.width - 30)
                            elide: Text.ElideRight
                            text: opt.modelData.identity || "Oynatıcı"
                            font.pixelSize: root.fs - 3
                            weight: opt.on ? 640 : 520
                            color: opt.on ? Theme.bright : optMa.containsMouse ? Theme.text : Theme.dim

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: optMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: seg.picked(opt.modelData)
                    }
                }
            }
        }
    }
}
