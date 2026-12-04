import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property int inner: 380 - 2 * 14

    property string expanded: ""

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var recorders: AudioNodes.recorders
    readonly property int streams: AudioNodes.outStreams.length

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var headsets: root.adapter ? Bluetooth.devices.values.filter(d => d.paired && d.icon.startsWith("audio")).sort((a, b) => b.connected - a.connected) : []

    function btLabel(d: var): string {
        return d.deviceName || d.name || d.address;
    }

    function btDetail(d: var): string {
        if (d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting)
            return "···";
        if (d.connected && d.batteryAvailable)
            return `${Math.round(d.battery * 100)}%`;
        return d.connected ? "bağlı" : "bağlan";
    }

    function kindOf(n: var): string {
        const name = n?.name ?? "";
        if (name.startsWith("bluez_"))
            return "Bluetooth";
        if (name.includes("hdmi"))
            return "HDMI";
        if (name.includes(".usb-"))
            return "USB";
        if (name.startsWith("alsa_"))
            return "Dahili";
        return name ? "Sanal" : "";
    }

    Component.onCompleted: Headset.watch(true)
    Component.onDestruction: Headset.watch(false)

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
        objects: [root.sink, root.source].concat(root.recorders)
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

                Label {
                    Layout.fillWidth: true
                    text: "Çıkış"
                }

                Item {
                    implicitWidth: appsRow.implicitWidth
                    implicitHeight: appsRow.implicitHeight
                    Layout.rightMargin: 4

                    Row {
                        id: appsRow
                        spacing: 5

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Uygulamalar"
                            font.pixelSize: root.fs - 4
                            weight: 650
                            color: appsMa.containsMouse ? Theme.bright : root.accent

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }

                        Rectangle {
                            visible: root.streams > 0
                            anchors.verticalCenter: parent.verticalCenter
                            implicitWidth: Math.max(16, countText.implicitWidth + 8)
                            implicitHeight: 16
                            radius: 8
                            color: Qt.alpha(root.accent, appsMa.containsMouse ? 0.24 : 0.14)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }

                            BarText {
                                id: countText
                                anchors.centerIn: parent
                                text: root.streams
                                font.pixelSize: root.fs - 5
                                weight: 700
                                color: root.accent
                            }
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Glyph.chevronRight
                            font.pixelSize: root.fs - 2
                            color: appsMa.containsMouse ? Theme.bright : root.accent
                        }
                    }

                    MouseArea {
                        id: appsMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Panels.popup = `audio-apps@${root.screenName}`
                    }
                }
            }

            Channel {
                id: out

                key: "out"
                node: root.sink
                devices: AudioNodes.sinks
                glyph: out.muted ? Glyph.volOff : out.volume > 0.66 ? Glyph.volHigh : out.volume > 0.33 ? Glyph.volMid : Glyph.volLow
                onPicked: node => Pipewire.preferredDefaultAudioSink = node
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Label {
                    Layout.fillWidth: true
                    text: "Giriş"
                }

                Rectangle {
                    id: micPill

                    readonly property bool busy: root.recorders.length > 0

                    Layout.rightMargin: 2
                    implicitWidth: micRow.implicitWidth + 16
                    implicitHeight: 20
                    radius: 10
                    color: busy ? Qt.alpha(Theme.hot, 0.12) : Qt.alpha(Theme.hoverRaised, 0.7)

                    Row {
                        id: micRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: micPill.busy ? Theme.hot : Qt.alpha(Theme.dim, 0.6)

                            SequentialAnimation on opacity {
                                running: root.recorders.length > 0 && root.visible
                                loops: Animation.Infinite
                                NumberAnimation {
                                    to: 0.35
                                    duration: 900
                                    easing.type: Easing.InOutSine
                                }
                                NumberAnimation {
                                    to: 1
                                    duration: 900
                                    easing.type: Easing.InOutSine
                                }
                            }
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: micPill.busy ? "Mikrofon kullanımda" : "Mikrofon boşta"
                            font.pixelSize: root.fs - 4
                            weight: 600
                            color: micPill.busy ? Theme.hot : Theme.dim
                        }
                    }
                }
            }

            Channel {
                id: mic

                key: "in"
                node: root.source
                devices: AudioNodes.sources
                glyph: mic.muted ? Glyph.micOff : Glyph.mic
                onPicked: node => Pipewire.preferredDefaultAudioSource = node

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.recorders.length > 0
                    spacing: 0

                    Divider {}

                    Flow {
                        Layout.fillWidth: true
                        Layout.margins: 10
                        spacing: 6

                        Repeater {
                            model: root.recorders

                            delegate: Rectangle {
                                id: chip

                                required property var modelData

                                implicitWidth: chipRow.implicitWidth + 18
                                implicitHeight: 22
                                radius: 11
                                color: Qt.alpha(Theme.hot, 0.1)
                                border.width: 1
                                border.color: Qt.alpha(Theme.hot, 0.28)

                                Row {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 5
                                        height: 5
                                        radius: 2.5
                                        color: Theme.hot
                                    }

                                    BarText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: AudioNodes.appName(chip.modelData)
                                        font.pixelSize: root.fs - 4
                                        weight: 600
                                        color: Theme.hot
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Label {
                visible: Headset.present
                Layout.topMargin: 4
                text: "Kulaklık"
            }

            Group {
                id: headset

                readonly property color tone: !Headset.online ? Theme.dim : Headset.charging ? Theme.green : Headset.level <= 25 ? Theme.hot : Theme.bright
                readonly property int cells: Headset.online ? Math.round(Math.max(0, Headset.level) / 25) : 0

                visible: Headset.present

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 52

                    RoundButton {
                        id: hsIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: String.fromCodePoint(0xF02CE)
                        tone: Headset.online ? Theme.bright : Theme.dim
                        onClicked: Headset.refresh()
                    }

                    Column {
                        anchors.left: hsIcon.right
                        anchors.leftMargin: 12
                        anchors.right: battery.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        BarText {
                            width: parent.width
                            text: Headset.name || "Kulaklık"
                            elide: Text.ElideRight
                            font.pixelSize: root.fs - 1
                            weight: 620
                            color: Headset.online ? Theme.bright : Theme.dim
                        }

                        BarText {
                            width: parent.width
                            text: !Headset.online ? "kapalı" : Headset.charging ? `şarjda · ${Headset.level}%` : `${Headset.level}%`
                            elide: Text.ElideRight
                            font.pixelSize: root.fs - 4
                            weight: 560
                            color: Headset.charging && Headset.online ? Theme.green : Headset.online && Headset.level <= 25 ? Theme.hot : Theme.dim
                        }
                    }

                    Row {
                        id: battery
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Rectangle {
                            width: 34
                            height: 17
                            radius: 5
                            color: "transparent"
                            border.width: 1.5
                            border.color: Qt.alpha(headset.tone, 0.6)

                            Row {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 2

                                Repeater {
                                    model: 4

                                    Rectangle {
                                        required property int index

                                        width: (parent.width - 6) / 4
                                        height: parent.height
                                        radius: 1.5
                                        color: index < headset.cells ? headset.tone : Theme.rule

                                        Behavior on color {
                                            ColorAnimation {
                                                duration: 140
                                            }
                                        }
                                    }
                                }
                            }

                            BarText {
                                visible: Headset.charging
                                anchors.centerIn: parent
                                text: String.fromCodePoint(0xF140B)
                                font.pixelSize: 13
                                color: Theme.ground
                                style: Text.Outline
                                styleColor: Theme.green
                            }
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: 7
                            radius: 1
                            color: Qt.alpha(headset.tone, 0.6)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: Headset.mixing && Headset.online
                    spacing: 8

                    Divider {}

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10

                        BarText {
                            text: `${String.fromCodePoint(0xF0297)}  Oyun`
                            font.pixelSize: root.fs - 3
                            weight: 600
                            color: Headset.balance <= 0.5 ? Theme.bright : Theme.dim
                        }

                        BarText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: Headset.balance === 0.5 ? "dengede" : Headset.balance < 0.5 ? `sohbet %${Headset.chat}` : `oyun %${Headset.game}`
                            font.pixelSize: root.fs - 4
                            weight: 520
                            color: Theme.dim
                        }

                        BarText {
                            text: `Sohbet  ${String.fromCodePoint(0xF0369)}`
                            font.pixelSize: root.fs - 3
                            weight: 600
                            color: Headset.balance >= 0.5 ? Theme.bright : Theme.dim
                        }
                    }

                    Item {
                        id: bars

                        readonly property int count: 25
                        readonly property int mid: Math.floor(bars.count / 2)
                        readonly property int lit: Math.round(Headset.balance * (bars.count - 1))

                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        Layout.bottomMargin: 10
                        implicitHeight: 16

                        Row {
                            anchors.centerIn: parent
                            spacing: (bars.width - bars.count * 3) / (bars.count - 1)

                            Repeater {
                                model: bars.count

                                Rectangle {
                                    required property int index

                                    readonly property bool on: index === bars.mid || (index >= Math.min(bars.mid, bars.lit) && index <= Math.max(bars.mid, bars.lit))

                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 3
                                    height: index === bars.lit ? 16 : index === bars.mid ? 12 : 8
                                    radius: 1.5
                                    color: index === bars.lit ? Theme.bright : on ? Theme.blue : Theme.rule

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.anim
                                        }
                                    }
                                    Behavior on height {
                                        NumberAnimation {
                                            duration: Theme.anim
                                            easing.type: Theme.ease
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                visible: !!root.adapter
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Label {
                    Layout.fillWidth: true
                    text: "Bluetooth"
                }

                Toggle {
                    on: root.adapter?.enabled ?? false
                    onToggled: root.adapter.enabled = !root.adapter.enabled
                }
            }

            Group {
                id: btGroup

                property int at: 0
                property bool lit: false

                visible: !!root.adapter && root.adapter.enabled && root.headsets.length > 0

                Item {
                    Layout.fillWidth: true
                    implicitHeight: btCol.implicitHeight

                    Rectangle {
                        width: parent.width
                        height: 34
                        y: btGroup.at * 34
                        radius: 8
                        color: Theme.hoverRaised
                        opacity: btGroup.lit ? 1 : 0

                        Behavior on y {
                            enabled: btGroup.lit
                            NumberAnimation {
                                duration: 180
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 140
                            }
                        }
                    }

                    Column {
                        id: btCol
                        width: parent.width

                        Repeater {
                            model: root.adapter?.enabled ? root.headsets : []

                            delegate: Item {
                                id: btRow

                                required property var modelData
                                required property int index
                                readonly property bool busy: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting

                                width: btCol.width
                                height: 34

                                BarText {
                                    id: btGlyph
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Glyph.headset
                                    font.pixelSize: root.fs
                                    color: btRow.modelData.connected ? Theme.green : Theme.dim
                                }

                                BarText {
                                    anchors.left: btGlyph.right
                                    anchors.leftMargin: 10
                                    anchors.right: btState.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.btLabel(btRow.modelData)
                                    elide: Text.ElideRight
                                    font.pixelSize: root.fs - 2
                                    weight: btRow.modelData.connected ? 620 : 500
                                    color: btRow.modelData.connected ? Theme.bright : Theme.text
                                }

                                BarText {
                                    id: btState
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: btMa.containsMouse && !btRow.busy ? (btRow.modelData.connected ? "Bağlantıyı kes" : "Bağlan") : root.btDetail(btRow.modelData)
                                    font.pixelSize: root.fs - 4
                                    weight: 600
                                    color: btMa.containsMouse && !btRow.busy ? root.accent : btRow.modelData.connected ? Theme.green : Theme.dim
                                }

                                MouseArea {
                                    id: btMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onContainsMouseChanged: {
                                        if (containsMouse) {
                                            btGroup.at = btRow.index;
                                            btGroup.lit = true;
                                        } else if (btGroup.at === btRow.index)
                                            btGroup.lit = false;
                                    }
                                    onClicked: if (btRow.modelData.connected)
                                        btRow.modelData.disconnect();
                                    else
                                        btRow.modelData.connect()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component Label: BarText {
        Layout.leftMargin: 4
        font.pixelSize: root.fs - 3
        weight: 650
        color: Theme.dim
    }

    component Divider: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 10
        Layout.rightMargin: 10
        implicitHeight: 1
        color: Qt.alpha(Theme.edge, 0.8)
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

    component RoundButton: Rectangle {
        id: rb

        property string glyph
        property color tone: Theme.bright
        property bool alert: false
        signal clicked

        width: 36
        height: 36
        radius: 10
        color: rb.alert ? Qt.alpha(Theme.hot, rbMa.containsMouse ? 0.22 : 0.14) : rbMa.containsMouse ? Theme.selRaised : Theme.hoverRaised
        border.width: 1
        border.color: rb.alert ? Qt.alpha(Theme.hot, 0.4) : Theme.edge
        scale: rbMa.pressed ? 0.92 : 1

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
            text: rb.glyph
            font.pixelSize: root.fs + 3
            color: rb.alert ? Theme.hot : rb.tone

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        MouseArea {
            id: rbMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rb.clicked()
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
        readonly property real cx: 8 + (fd.width - 16) * fd.shown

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

        Layout.fillWidth: true
        implicitHeight: 24

        Rectangle {
            id: groove
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: fd.active ? 8 : 6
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
            width: fd.active ? 28 : 16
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
            width: fd.active ? 18 : 14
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
            onPressed: e => fd.report((e.x - 8) / (fd.width - 16))
            onPositionChanged: e => {
                if (pressed)
                    fd.report((e.x - 8) / (fd.width - 16));
            }
            onWheel: e => fd.report(fd.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    component Channel: Group {
        id: dev

        required property string key
        required property var node
        required property string glyph
        required property var devices
        signal picked(var node)

        readonly property var audio: dev.node?.audio ?? null
        readonly property bool muted: dev.audio?.muted ?? false
        readonly property real volume: dev.audio?.volume ?? 0
        readonly property bool selectable: dev.devices.length > 1
        readonly property bool expanded: root.expanded === dev.key
        property int at: 0
        property bool lit: false

        visible: !!dev.node

        Item {
            Layout.fillWidth: true
            implicitHeight: 50

            RoundButton {
                id: muteBtn
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                glyph: dev.glyph
                alert: dev.muted
                onClicked: if (dev.audio)
                    dev.audio.muted = !dev.muted
            }

            Item {
                id: nameBox
                anchors.left: muteBtn.right
                anchors.leftMargin: 12
                anchors.right: readout.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                height: nameCol.implicitHeight

                Column {
                    id: nameCol
                    width: parent.width
                    spacing: 2

                    Row {
                        spacing: 6
                        width: parent.width

                        BarText {
                            id: name
                            width: Math.min(implicitWidth, nameCol.width - (chev.visible ? chev.width + 6 : 0))
                            text: dev.node?.description ?? ""
                            elide: Text.ElideRight
                            font.pixelSize: root.fs - 1
                            weight: 620
                            color: nameMa.containsMouse ? Theme.bright : Theme.text

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }

                        BarText {
                            id: chev
                            visible: dev.selectable
                            anchors.verticalCenter: name.verticalCenter
                            text: Glyph.chevronDown
                            font.pixelSize: root.fs - 2
                            color: nameMa.containsMouse || dev.expanded ? Theme.text : Theme.dim
                            rotation: dev.expanded ? 180 : 0

                            Behavior on rotation {
                                NumberAnimation {
                                    duration: 220
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }

                    BarText {
                        width: parent.width
                        text: [root.kindOf(dev.node), dev.selectable ? `${dev.devices.length} cihaz` : ""].filter(s => s).join("  ·  ")
                        elide: Text.ElideRight
                        font.pixelSize: root.fs - 4
                        weight: 500
                        color: Theme.dim
                    }
                }

                MouseArea {
                    id: nameMa
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: dev.selectable
                    enabled: dev.selectable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = dev.expanded ? "" : dev.key
                }
            }

            Item {
                id: readout
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: dev.muted ? mutedPill.width : pct.implicitWidth + pctSign.implicitWidth + 1
                height: 28

                BarText {
                    id: pct
                    visible: !dev.muted
                    anchors.right: pctSign.left
                    anchors.rightMargin: 1
                    anchors.baseline: pctSign.baseline
                    text: Math.round(fader.shown * 100)
                    font.pixelSize: root.fs + 8
                    weight: 420
                    color: Theme.bright
                }

                BarText {
                    id: pctSign
                    visible: !dev.muted
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 3
                    text: "%"
                    font.pixelSize: root.fs - 3
                    weight: 560
                    color: Theme.dim
                }

                Rectangle {
                    id: mutedPill
                    visible: dev.muted
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: mutedText.implicitWidth + 16
                    height: 22
                    radius: 11
                    color: Qt.alpha(Theme.hot, 0.12)

                    BarText {
                        id: mutedText
                        anchors.centerIn: parent
                        text: "Sessiz"
                        font.pixelSize: root.fs - 4
                        weight: 650
                        color: Theme.hot
                    }
                }
            }
        }

        Fader {
            id: fader
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.bottomMargin: 6
            value: dev.muted ? 0 : dev.volume
            muted: dev.muted
            onMoved: fraction => {
                if (!dev.audio)
                    return;
                dev.audio.muted = false;
                dev.audio.volume = fraction;
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: dev.expanded
            spacing: 4

            Divider {}

            Item {
                Layout.fillWidth: true
                implicitHeight: devCol.implicitHeight

                Rectangle {
                    width: parent.width
                    height: 32
                    y: dev.at * 32
                    radius: 8
                    color: Theme.hoverRaised
                    opacity: dev.lit ? 1 : 0

                    Behavior on y {
                        enabled: dev.lit
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 140
                        }
                    }
                }

                Column {
                    id: devCol
                    width: parent.width

                    Repeater {
                        model: dev.devices

                        delegate: Item {
                            id: option

                            required property var modelData
                            required property int index
                            readonly property bool current: dev.node?.id === modelData.id

                            width: devCol.width
                            height: 32

                            Rectangle {
                                id: radio
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 14
                                radius: 7
                                color: option.current ? root.accent : "transparent"
                                border.width: option.current ? 0 : 1.5
                                border.color: optionMa.containsMouse ? Theme.text : Theme.dim

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: option.current ? 6 : 0
                                    height: width
                                    radius: width / 2
                                    color: Theme.ground

                                    Behavior on width {
                                        NumberAnimation {
                                            duration: 160
                                            easing.type: Easing.OutBack
                                        }
                                    }
                                }
                            }

                            BarText {
                                anchors.left: radio.right
                                anchors.leftMargin: 10
                                anchors.right: kind.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: option.modelData.description || option.modelData.name
                                elide: Text.ElideRight
                                font.pixelSize: root.fs - 2
                                weight: option.current ? 600 : 500
                                color: option.current ? Theme.bright : Theme.text
                            }

                            BarText {
                                id: kind
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.kindOf(option.modelData)
                                font.pixelSize: root.fs - 4
                                weight: 500
                                color: Theme.dim
                            }

                            MouseArea {
                                id: optionMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onContainsMouseChanged: {
                                    if (containsMouse) {
                                        dev.at = option.index;
                                        dev.lit = true;
                                    } else if (dev.at === option.index)
                                        dev.lit = false;
                                }
                                onClicked: {
                                    dev.picked(option.modelData);
                                    root.expanded = "";
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
