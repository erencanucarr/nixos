import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property int inner: 380 - 2 * 14

    readonly property var profiles: [
        { profile: PowerProfile.PowerSaver, glyph: Glyph.saver, name: "Tasarruf", tone: Theme.green, detail: "Daha az güç, daha serin ve sessiz." },
        { profile: PowerProfile.Balanced, glyph: Glyph.balanced, name: "Dengeli", tone: Theme.bright, detail: "Varsayılan, çoğu iş için yeterli." },
        { profile: PowerProfile.Performance, glyph: Glyph.perf, name: "Performans", tone: Theme.hot, detail: "En hızlı tepki, daha çok güç ve ısı." }
    ].filter(p => p.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)

    readonly property var actions: [
        { glyph: Glyph.lock, name: "Kilitle", cmd: ["loginctl", "lock-session"], row: 0 },
        { glyph: Glyph.sleep, name: "Uyku", cmd: ["systemctl", "suspend"], row: 0 },
        { glyph: Glyph.logout, name: "Oturumu kapat", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"], row: 1, danger: true },
        { glyph: Glyph.reboot, name: "Yeniden başlat", cmd: ["systemctl", "reboot"], row: 1, danger: true },
        { glyph: Glyph.power, name: "Kapat", cmd: ["systemctl", "poweroff"], row: 1, danger: true }
    ]

    readonly property var spans: [
        { name: "30 dk", minutes: 30 },
        { name: "1 sa", minutes: 60 },
        { name: "2 sa", minutes: 120 },
        { name: "Sürekli", minutes: 0 }
    ]

    readonly property int active: PowerProfiles.profile
    readonly property var current: root.profiles.find(p => p.profile === root.active) ?? null
    readonly property color tone: root.current?.tone ?? Theme.dim
    readonly property real awakeLeftRatio: Panels.awakeSpan > 0 ? Math.max(0, Math.min(1, (Panels.awakeUntil - Panels.now) / (Panels.awakeSpan * 60000))) : 0

    property var shownProfile: root.current
    property real uptime: 0

    function run(a: var): void {
        Panels.popup = "";
        Quickshell.execDetached(a.cmd);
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

    alignRight: true
    contentWidth: 380
    contentHeight: body.implicitHeight + 28

    onCurrentChanged: describe.restart()

    Behavior on contentHeight {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: describe

        NumberAnimation {
            target: detailRow
            property: "opacity"
            to: 0
            duration: 90
        }
        ScriptAction {
            script: root.shownProfile = root.current
        }
        NumberAnimation {
            target: detailRow
            property: "opacity"
            to: 1
            duration: 180
            easing.type: Easing.OutCubic
        }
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

    Timer {
        interval: 60000
        running: root.visible
        repeat: true
        onTriggered: uptimeFile.reload()
    }

    Item {
        anchors.fill: parent
        clip: true

        ColumnLayout {
            id: body

            x: 14
            y: 14
            width: root.inner
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                spacing: 12

                Rectangle {
                    implicitWidth: 42
                    implicitHeight: 42
                    radius: 21
                    color: Qt.alpha(root.tone, 0.08)
                    border.width: 1.5
                    border.color: Qt.alpha(root.tone, 0.5)

                    Behavior on color {
                        ColorAnimation {
                            duration: 240
                        }
                    }
                    Behavior on border.color {
                        ColorAnimation {
                            duration: 240
                        }
                    }

                    BarText {
                        anchors.centerIn: parent
                        text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase()
                        font.pixelSize: 17
                        weight: 650
                        color: Theme.bright
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    BarText {
                        Layout.fillWidth: true
                        text: `${Quickshell.env("USER")}@${hostFile.text().trim()}`
                        elide: Text.ElideRight
                        font.pixelSize: root.fs + 1
                        weight: 650
                        color: Theme.bright
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            visible: !!root.current
                            implicitWidth: profilePill.implicitWidth + 14
                            implicitHeight: 18
                            radius: 9
                            color: Qt.alpha(root.tone, 0.12)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 240
                                }
                            }
                            Behavior on implicitWidth {
                                NumberAnimation {
                                    duration: 200
                                    easing.type: Easing.OutCubic
                                }
                            }

                            BarText {
                                id: profilePill
                                anchors.centerIn: parent
                                text: root.current ? `${root.current.glyph}  ${root.current.name}` : ""
                                font.pixelSize: root.fs - 5
                                weight: 620
                                color: root.tone

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 240
                                    }
                                }
                            }
                        }

                        BarText {
                            Layout.fillWidth: true
                            text: `Açık  ·  ${root.since(root.uptime)}`
                            elide: Text.ElideRight
                            font.pixelSize: root.fs - 4
                            weight: 500
                            color: Theme.dim
                        }
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 4
                    visible: opacity > 0
                    opacity: Panels.awake ? 1 : 0
                    scale: Panels.awake ? 1 : 0.85
                    implicitWidth: pillRow.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: Qt.alpha(Theme.green, 0.12)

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

                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.green

                            SequentialAnimation on opacity {
                                running: Panels.awake && root.visible
                                loops: Animation.Infinite
                                NumberAnimation {
                                    to: 0.35
                                    duration: 1100
                                    easing.type: Easing.InOutSine
                                }
                                NumberAnimation {
                                    to: 1
                                    duration: 1100
                                    easing.type: Easing.InOutSine
                                }
                            }
                        }

                        BarText {
                            text: "Uyanık"
                            font.pixelSize: root.fs - 4
                            weight: 600
                            color: Theme.green
                        }
                    }
                }
            }

            Label {
                Layout.topMargin: 2
                text: "Güç profili"
            }

            Slider {
                options: root.profiles
                index: root.profiles.findIndex(o => root.active === o.profile)
                onPicked: o => PowerProfiles.profile = o.profile
            }

            RowLayout {
                id: detailRow

                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                visible: !!root.shownProfile
                spacing: 7

                BarText {
                    Layout.alignment: Qt.AlignTop
                    text: root.shownProfile?.glyph ?? ""
                    font.pixelSize: root.fs - 2
                    color: root.shownProfile?.tone ?? Theme.dim
                }

                BarText {
                    Layout.fillWidth: true
                    text: root.shownProfile?.detail ?? ""
                    wrapMode: Text.Wrap
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
                implicitHeight: degradeText.implicitHeight + 14
                radius: 9
                color: Qt.alpha(Theme.hot, 0.12)
                border.width: 1
                border.color: Qt.alpha(Theme.hot, 0.3)

                BarText {
                    id: degradeText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    text: `${Glyph.warn}  ${PowerProfiles.degradationReason === PerformanceDegradationReason.HighTemperature ? "Yüksek sıcaklık, işlemci kısıldı" : "İşlemci kısıldı"}`
                    wrapMode: Text.Wrap
                    font.pixelSize: root.fs - 3
                    weight: 540
                    color: Theme.hot
                }
            }

            Group {
                visible: PowerProfiles.holds.length > 0

                Repeater {
                    model: PowerProfiles.holds

                    delegate: Item {
                        id: hold

                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        implicitHeight: 32

                        Rectangle {
                            visible: hold.index < PowerProfiles.holds.length - 1
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            height: 1
                            color: Qt.alpha(Theme.edge, 0.8)
                        }

                        BarText {
                            id: holdApp
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: hold.modelData.applicationId
                            font.pixelSize: root.fs - 3
                            weight: 520
                            color: Theme.dim
                        }

                        BarText {
                            anchors.left: holdApp.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: hold.modelData.reason || "profili tutuyor"
                            elide: Text.ElideRight
                            font.pixelSize: root.fs - 3
                            weight: 520
                            color: Theme.text
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Label {
                    Layout.fillWidth: true
                    text: "Uyanık kal"
                }

                Toggle {
                    on: Panels.awake
                    onToggled: Panels.setAwake(Panels.awake ? Panels.awakeSpan : 0)
                }
            }

            Slider {
                options: root.spans
                tone: Theme.green
                index: Panels.awake ? root.spans.findIndex(o => Panels.awakeSpan === o.minutes) : -1
                onPicked: o => Panels.setAwake(o.minutes)
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 7

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    BarText {
                        text: Panels.awake ? Glyph.awake : Glyph.sleepAllowed
                        font.pixelSize: root.fs - 2
                        color: Panels.awake ? Theme.green : Theme.dim

                        Behavior on color {
                            ColorAnimation {
                                duration: 180
                            }
                        }
                    }

                    BarText {
                        Layout.fillWidth: true
                        text: !Panels.awake ? "Ekran kapanabilir, sistem uyuyabilir" : Panels.awakeUntil > 0 ? "Ekran açık kalacak" : "Sen kapatana kadar"
                        elide: Text.ElideRight
                        font.pixelSize: root.fs - 4
                        weight: 500
                        color: Theme.dim
                    }

                    BarText {
                        visible: Panels.awake
                        text: Panels.awakeUntil > 0 ? `${Panels.awakeLeft()} kaldı` : "∞"
                        font.pixelSize: Panels.awakeUntil > 0 ? root.fs - 4 : root.fs + 1
                        weight: 600
                        color: Theme.green
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: Panels.awake && Panels.awakeUntil > 0
                    implicitHeight: 3
                    radius: 1.5
                    color: Qt.alpha(Theme.green, 0.14)

                    Rectangle {
                        width: parent.width * root.awakeLeftRatio
                        height: parent.height
                        radius: 1.5
                        color: Theme.green

                        Behavior on width {
                            NumberAnimation {
                                duration: 600
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }

            Label {
                Layout.topMargin: 4
                text: "Oturum"
            }

            Rectangle {
                id: deck

                property int hovered: -1
                property int shown: 0
                readonly property int gap: 4
                readonly property int tileH: 70
                readonly property var rows: [root.actions.filter(a => a.row === 0).length, root.actions.filter(a => a.row === 1).length]
                readonly property Item target: tiles.count > 0 ? tiles.itemAt(deck.shown) : null
                readonly property bool targetDanger: deck.target ? deck.target.danger : false
                readonly property bool targetDown: deck.target ? deck.target.down : false

                Layout.fillWidth: true
                implicitHeight: 4 + 2 * deck.tileH + 9 + 4
                radius: 12
                color: Qt.alpha(Theme.ground, 0.45)
                border.width: 1
                border.color: Theme.edge

                onHoveredChanged: if (deck.hovered >= 0)
                    deck.shown = deck.hovered

                Rectangle {
                    x: deck.target ? deck.target.x : 0
                    y: deck.target ? deck.target.y : 0
                    width: deck.target ? deck.target.width : 0
                    height: deck.tileH
                    radius: 8
                    scale: deck.targetDown ? 0.96 : 1
                    opacity: deck.hovered >= 0 ? 1 : 0
                    color: deck.targetDanger ? Qt.alpha(Theme.hot, deck.targetDown ? 0.18 : 0.12) : Qt.alpha(Theme.bright, deck.targetDown ? 0.09 : 0.06)
                    border.width: 1
                    border.color: deck.targetDanger ? Qt.alpha(Theme.hot, 0.28) : Qt.alpha(Theme.bright, 0.08)

                    Behavior on x {
                        enabled: deck.hovered >= 0
                        NumberAnimation {
                            duration: 170
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on y {
                        enabled: deck.hovered >= 0
                        NumberAnimation {
                            duration: 170
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on width {
                        enabled: deck.hovered >= 0
                        NumberAnimation {
                            duration: 170
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 110
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 140
                        }
                    }
                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }
                }

                Rectangle {
                    x: 14
                    y: 4 + deck.tileH + 4
                    width: deck.width - 28
                    height: 1
                    color: Qt.alpha(Theme.edge, 0.8)
                }

                Repeater {
                    id: tiles

                    model: root.actions

                    delegate: Item {
                        id: tile

                        required property var modelData
                        required property int index
                        readonly property bool danger: modelData.danger === true
                        readonly property int n: deck.rows[modelData.row]
                        readonly property int col: tile.index - (modelData.row === 1 ? deck.rows[0] : 0)
                        readonly property real cell: (deck.width - 8 - (tile.n - 1) * deck.gap) / tile.n
                        readonly property bool lit: deck.hovered === tile.index
                        readonly property bool down: tileMa.pressed
                        readonly property color ink: tile.danger ? Theme.hot : Theme.bright

                        x: 4 + tile.col * (tile.cell + deck.gap)
                        y: modelData.row === 0 ? 4 : 4 + deck.tileH + 9
                        width: tile.cell
                        height: deck.tileH

                        Column {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: tile.lit && !tile.down ? -2 : 0
                            spacing: 7
                            scale: tile.down ? 0.96 : 1

                            Behavior on anchors.verticalCenterOffset {
                                NumberAnimation {
                                    duration: 180
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Behavior on scale {
                                NumberAnimation {
                                    duration: 110
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 30
                                height: 30
                                radius: 8
                                color: tile.lit ? Qt.alpha(tile.ink, tile.danger ? 0.16 : 0.1) : Theme.selRaised
                                border.width: 1
                                border.color: tile.lit ? Qt.alpha(tile.ink, tile.danger ? 0.3 : 0.12) : Qt.alpha(Theme.bright, 0.04)

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 140
                                    }
                                }
                                Behavior on border.color {
                                    ColorAnimation {
                                        duration: 140
                                    }
                                }

                                BarText {
                                    anchors.centerIn: parent
                                    text: tile.modelData.glyph
                                    font.pixelSize: 16
                                    color: tile.lit ? tile.ink : Theme.text

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 140
                                        }
                                    }
                                }
                            }

                            BarText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.name
                                font.pixelSize: root.fs - 4
                                weight: tile.lit ? 600 : 540
                                color: tile.lit ? tile.ink : Theme.dim

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 140
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: tileMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: {
                                if (containsMouse)
                                    deck.hovered = tile.index;
                                else if (deck.hovered === tile.index)
                                    deck.hovered = -1;
                            }
                            onClicked: root.run(tile.modelData)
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

    component Group: Rectangle {
        id: grp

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

    component Slider: Rectangle {
        id: seg

        required property var options
        property int index: -1
        property int last: Math.max(0, seg.index)
        property color tone: Theme.bright
        readonly property color thumbTone: seg.options[seg.last]?.tone ?? seg.tone
        signal picked(var option)

        Layout.fillWidth: true
        implicitHeight: 32
        radius: 9
        color: Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: Theme.edge

        readonly property real cell: (width - 6) / Math.max(1, options.length)

        onIndexChanged: if (seg.index >= 0)
            seg.last = seg.index

        Rectangle {
            x: 3 + seg.last * seg.cell
            y: 3
            width: seg.cell
            height: seg.height - 6
            radius: 7
            opacity: seg.index >= 0 ? 1 : 0
            color: Qt.alpha(seg.thumbTone, 0.13)
            border.width: 1
            border.color: Qt.alpha(seg.thumbTone, 0.32)

            Behavior on x {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutBack
                    easing.overshoot: 0.6
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 240
                }
            }
            Behavior on border.color {
                ColorAnimation {
                    duration: 240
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
                    readonly property color tone: opt.modelData.tone ?? seg.tone

                    width: seg.cell
                    height: parent.height

                    BarText {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 8)
                        elide: Text.ElideRight
                        text: opt.modelData.glyph ? `${opt.modelData.glyph}  ${opt.modelData.name}` : opt.modelData.name
                        font.pixelSize: root.fs - 3
                        weight: opt.on ? 640 : 520
                        color: opt.on ? opt.tone : optMa.containsMouse ? Theme.text : Theme.dim

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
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
