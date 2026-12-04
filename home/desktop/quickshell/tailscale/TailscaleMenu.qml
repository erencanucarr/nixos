import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property int inner: 380 - 2 * 14
    readonly property color well: Qt.tint(Theme.raised, Qt.alpha(Theme.ground, 0.45))
    readonly property string mono: "JetBrainsMono Nerd Font"

    readonly property var ts: TailscaleData
    property bool taildrop: false
    property string query: ""

    readonly property bool online: ts.running
    readonly property string stateText: ts.running ? (ts.tailnet || "Bağlı") : ts.needsLogin ? "Giriş gerekli" : ts.state === "Stopped" ? "Bağlantı kapalı" : ts.state === "Starting" ? "Bağlanıyor…" : "Servis çalışmıyor"
    readonly property var shownPeers: {
        const q = root.query.trim().toLowerCase();
        if (!q)
            return root.ts.peers;
        return root.ts.peers.filter(p => [p.name, p.ip4, p.os, p.dns].some(s => (s ?? "").toLowerCase().includes(q)));
    }
    readonly property var exitOptions: [
        {
            name: "Kapalı",
            ip4: "",
            online: true,
            off: true
        }
    ].concat(ts.exitNodes)
    readonly property int exitIndex: exitOptions.findIndex(o => o.off ? ts.exitNode === "" : o.exitActive === true)

    function osGlyph(os: string): string {
        const m = {
            Linux: 0xF033D,
            Windows: 0xF05B3,
            macOS: 0xF0035,
            iOS: 0xF0035,
            Android: 0xF0032
        };
        return String.fromCodePoint(m[os] ?? 0xF0379);
    }

    function pickExit(o: var): void {
        if (!o.online || root.exitOptions.indexOf(o) === root.exitIndex)
            return;
        TailscaleData.useExit(o.off ? "" : (o.ip4 || o.name));
    }

    alignRight: true
    contentWidth: 380
    contentHeight: body.implicitHeight + 28

    Behavior on contentHeight {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    FileView {
        path: "/etc/ecu/taildrop.json"
        printErrors: false
        onLoaded: {
            try {
                root.taildrop = JSON.parse(text()).enable === true;
            } catch (e) {
                root.taildrop = false;
            }
        }
    }

    onVisibleChanged: TailscaleData.watching = visible
    Component.onCompleted: TailscaleData.watching = visible
    Component.onDestruction: TailscaleData.watching = false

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
                color: root.online ? Qt.alpha(Theme.green, 0.14) : Theme.hoverRaised
                border.width: 1
                border.color: root.online ? Qt.alpha(Theme.green, 0.35) : Theme.edge

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }

                TailscaleIcon {
                    anchors.centerIn: parent
                    dot: 4.4
                    lit: root.online
                    color: root.online ? Theme.green : Theme.dim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    BarText {
                        Layout.maximumWidth: root.inner - 170
                        text: root.online ? (root.ts.self.name || "Tailscale") : "Tailscale"
                        elide: Text.ElideRight
                        font.pixelSize: root.fs + 1
                        weight: 650
                        color: Theme.bright

                        MouseArea {
                            id: nameMa
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            enabled: root.online && !!root.ts.self.name
                            cursorShape: Qt.PointingHandCursor
                            onClicked: TailscaleData.copy(root.ts.self.name)
                        }
                    }

                    BarText {
                        text: Glyph.copy
                        font.pixelSize: root.fs - 3
                        color: Theme.dim
                        opacity: nameMa.containsMouse ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 140
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    text: root.online ? [root.ts.tailnet, root.ts.self.os].filter(s => s).join("  ·  ") : root.stateText
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }
            }

            Pill {
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 4
            }
        }

        Group {
            visible: root.online

            Line {
                label: "Tailscale IP"
                value: root.ts.self.ip4 ?? ""
                copier: TailscaleData.copy
            }
            Line {
                visible: !!root.ts.self.ip6
                label: "IPv6"
                value: root.ts.self.ip6 ?? ""
                copier: TailscaleData.copy
            }
            Line {
                label: "MagicDNS"
                value: root.ts.self.dns ?? ""
                copier: TailscaleData.copy
                last: true
            }
        }

        Rectangle {
            visible: !root.online
            Layout.fillWidth: true
            implicitHeight: emptyCol.implicitHeight + 28
            radius: 12
            color: Qt.alpha(Theme.ground, 0.45)
            border.width: 1
            border.color: Theme.edge

            ColumnLayout {
                id: emptyCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 16
                spacing: 4

                BarText {
                    Layout.fillWidth: true
                    text: root.ts.needsLogin ? "Bu cihaz tailnet'e bağlı değil" : root.ts.state === "Stopped" ? "Tailscale kapalı" : root.ts.state === "Starting" ? "Bağlantı kuruluyor" : "Tailscale servisine ulaşılamıyor"
                    font.pixelSize: root.fs - 2
                    weight: 600
                    color: Theme.text
                }

                BarText {
                    Layout.fillWidth: true
                    text: root.ts.needsLogin ? "Giriş yapınca cihazların ve çıkış düğümlerin burada görünür." : "Bağlanınca tailnet'teki cihazlar, çıkış düğümleri ve servisler burada görünür."
                    wrapMode: Text.Wrap
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }
            }
        }

        ColumnLayout {
            visible: root.online
            Layout.fillWidth: true
            spacing: 8

            Head {
                title: "Cihazlar"
                extra: `${root.ts.onlineCount} / ${root.ts.peers.length} çevrimiçi`
                extraTone: root.ts.onlineCount > 0 ? Theme.green : Theme.dim
            }

            Search {
                visible: root.ts.peers.length > 6
            }

            Group {
                BarText {
                    visible: root.shownPeers.length === 0
                    Layout.margins: 10
                    text: root.ts.peers.length === 0 ? "Bu tailnet'te başka cihaz yok" : "Eşleşen cihaz yok"
                    font.pixelSize: root.fs - 3
                    weight: 500
                    color: Theme.dim
                }

                Flickable {
                    visible: root.shownPeers.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(peerCol.implicitHeight, 6 * 44)
                    contentHeight: peerCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: peerCol
                        width: parent.width

                        Repeater {
                            id: peerRep
                            model: root.shownPeers

                            delegate: Peer {
                                width: peerCol.width
                                last: index === peerRep.count - 1
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            visible: root.online && root.ts.exitNodes.length > 0
            Layout.fillWidth: true
            spacing: 8

            Head {
                title: "Çıkış düğümü"
                extra: root.ts.exitNode ? `trafik ${root.ts.exitNode} üzerinden` : ""
                extraTone: root.accent
            }

            Slider {
                visible: root.exitOptions.length <= 3
                options: root.exitOptions
                index: root.exitIndex
                onPicked: o => root.pickExit(o)
            }

            Group {
                visible: root.exitOptions.length > 3

                Repeater {
                    id: exitRep
                    model: root.exitOptions

                    delegate: Radio {
                        last: index === exitRep.count - 1
                    }
                }
            }
        }

        ColumnLayout {
            visible: root.online && root.ts.services.length > 0
            Layout.fillWidth: true
            spacing: 8

            Head {
                title: "Servisler"
                extra: root.ts.probing ? "kontrol ediliyor…" : `${root.ts.servicesUp} / ${root.ts.services.length} yanıt veriyor`
                extraTone: root.ts.probing ? Theme.dim : root.ts.servicesUp === root.ts.services.length ? Theme.green : Theme.hot
                action: "Yenile"
                busy: root.ts.probing
                onActed: TailscaleData.probe()
            }

            Group {
                Repeater {
                    id: svcRep
                    model: root.ts.services

                    delegate: Service {
                        last: index === svcRep.count - 1
                    }
                }
            }
        }

        Notice {}

        Button {
            visible: !root.online
            Layout.fillWidth: true
            kind: "primary"
            text: root.ts.busy ? "İşleniyor…" : root.ts.needsLogin ? "Giriş yap" : "Bağlan"
            hint: root.ts.needsLogin && !root.ts.busy ? "tarayıcıda açılır" : ""
            enabled: !root.ts.busy
            onClicked: root.ts.needsLogin ? TailscaleData.login() : TailscaleData.setUp(true)
        }

        Group {
            Nav {
                glyph: String.fromCodePoint(0xF059F)
                label: "Yönetim paneli"
                external: true
                last: true
                onClicked: {
                    Qt.openUrlExternally("https://login.tailscale.com/admin/machines");
                    Panels.popup = "";
                }
            }
        }

        RowLayout {
            visible: root.online
            Layout.fillWidth: true
            spacing: 8

            Button {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                kind: "danger"
                glyph: Glyph.power
                text: root.ts.busy ? "İşleniyor…" : "Bağlantıyı kes"
                enabled: !root.ts.busy
                onClicked: TailscaleData.setUp(false)
            }

            Button {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                kind: "ghost"
                glyph: Glyph.logout
                text: "Oturumu kapat"
                enabled: !root.ts.busy
                onClicked: TailscaleData.run(["logout"], "Oturum kapatıldı")
            }
        }
    }

    component Pulse: Rectangle {
        id: pulse

        property bool live: true

        width: 6
        height: 6
        radius: 3

        SequentialAnimation on opacity {
            running: pulse.live && root.visible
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

    component Pill: Rectangle {
        id: pill

        readonly property color tone: root.ts.busy || root.ts.state === "Starting" ? Theme.dim : root.online ? Theme.green : root.ts.state === "Stopped" ? Theme.dim : Theme.hot
        readonly property string label: root.ts.busy ? "İşleniyor" : root.online ? "Bağlı" : root.ts.state === "Stopped" ? "Kapalı" : root.ts.state === "Starting" ? "Bağlanıyor" : root.ts.needsLogin ? "Giriş gerekli" : "Çalışmıyor"

        implicitWidth: pillRow.implicitWidth + 16
        implicitHeight: 22
        radius: 11
        color: Qt.alpha(pill.tone, 0.12)
        border.width: 1
        border.color: Qt.alpha(pill.tone, 0.22)

        Behavior on implicitWidth {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: 200
            }
        }

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 6

            Pulse {
                anchors.verticalCenter: parent.verticalCenter
                live: root.online || root.ts.busy || root.ts.state === "Starting"
                color: pill.tone
            }

            BarText {
                text: pill.label
                font.pixelSize: root.fs - 4
                weight: 600
                color: pill.tone
            }
        }
    }

    component Head: RowLayout {
        id: head

        required property string title
        property string extra: ""
        property color extraTone: Theme.dim
        property string action: ""
        property bool busy: false
        signal acted

        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        spacing: 10

        BarText {
            text: head.title
            font.pixelSize: root.fs - 3
            weight: 650
            color: Theme.dim
        }

        Item {
            Layout.fillWidth: true
        }

        BarText {
            visible: head.extra !== ""
            Layout.maximumWidth: root.inner - 160
            text: head.extra
            elide: Text.ElideRight
            font.pixelSize: root.fs - 4
            weight: 550
            color: head.extraTone
        }

        BarText {
            visible: head.action !== ""
            text: head.action
            font.pixelSize: root.fs - 4
            weight: 650
            opacity: head.busy ? 0.45 : 1
            color: headMa.containsMouse ? Theme.dim : root.accent

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }

            MouseArea {
                id: headMa
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                enabled: !head.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: head.acted()
            }
        }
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

    component Divider: Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: 10
        height: 1
        color: Qt.alpha(Theme.edge, 0.8)
    }

    component Fill: Rectangle {
        property bool on: false

        anchors.fill: parent
        radius: 8
        color: on ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    component Line: Item {
        id: line

        required property string label
        property string value: ""
        property var copier: null
        property bool last: false
        readonly property bool copyable: line.copier !== null && line.value !== ""
        readonly property bool hot: lineMa.containsMouse && line.copyable

        Layout.fillWidth: true
        implicitHeight: 32

        Fill {
            on: line.hot
        }

        Divider {
            visible: !line.last
            anchors.leftMargin: 10
        }

        BarText {
            id: lineLabel
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: line.label
            font.pixelSize: root.fs - 3
            weight: 520
            color: Theme.dim
        }

        BarText {
            anchors.left: lineLabel.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: line.hot ? 32 : 10
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: line.value || "—"
            elide: Text.ElideLeft
            font.family: root.mono
            font.pixelSize: root.fs - 3
            color: line.hot ? Theme.bright : Theme.text

            Behavior on anchors.rightMargin {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
        }

        BarText {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: Glyph.copy
            font.pixelSize: root.fs - 2
            color: Theme.dim
            opacity: line.hot ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
        }

        MouseArea {
            id: lineMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: line.copyable
            cursorShape: Qt.PointingHandCursor
            onClicked: line.copier(line.value)
        }
    }

    component Badge: Rectangle {
        id: badge

        required property string text
        property color tone: Theme.dim
        property bool tinted: false

        implicitWidth: badgeText.implicitWidth + 12
        implicitHeight: 17
        radius: 5
        color: badge.tinted ? Qt.alpha(badge.tone, 0.14) : Theme.selRaised
        border.width: 1
        border.color: badge.tinted ? Qt.alpha(badge.tone, 0.3) : Qt.alpha(Theme.bright, 0.05)

        BarText {
            id: badgeText
            anchors.centerIn: parent
            text: badge.text
            font.pixelSize: root.fs - 5
            weight: 600
            color: badge.tone
        }
    }

    component Peer: Item {
        id: peer

        required property var modelData
        required property int index
        property bool last: false
        readonly property bool on: peer.modelData.online
        readonly property bool hot: peerMa.containsMouse || sendMa.containsMouse
        readonly property bool canSend: root.taildrop && peer.modelData.mine

        implicitHeight: 44

        Fill {
            on: peer.hot
        }

        Divider {
            visible: !peer.last
            anchors.leftMargin: 48
        }

        Rectangle {
            id: osBox
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 30
            radius: 9
            color: peer.on ? Theme.selRaised : Qt.alpha(Theme.selRaised, 0.45)
            border.width: 1
            border.color: Qt.alpha(Theme.bright, peer.on ? 0.06 : 0.03)

            BarText {
                anchors.centerIn: parent
                text: root.osGlyph(peer.modelData.os)
                font.pixelSize: root.fs + 1
                color: peer.on ? Theme.text : Qt.alpha(Theme.dim, 0.7)
            }

            Rectangle {
                visible: peer.on
                x: parent.width - 8
                y: parent.height - 8
                width: 10
                height: 10
                radius: 5
                color: root.well

                Rectangle {
                    anchors.centerIn: parent
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.green
                    opacity: 0.5
                    scale: 1

                    SequentialAnimation on scale {
                        running: peer.on && root.visible
                        loops: Animation.Infinite
                        PauseAnimation {
                            duration: 400 + (peer.index % 4) * 350
                        }
                        NumberAnimation {
                            from: 1
                            to: 2.3
                            duration: 1400
                            easing.type: Easing.OutCubic
                        }
                    }
                    SequentialAnimation on opacity {
                        running: peer.on && root.visible
                        loops: Animation.Infinite
                        PauseAnimation {
                            duration: 400 + (peer.index % 4) * 350
                        }
                        NumberAnimation {
                            from: 0.5
                            to: 0
                            duration: 1400
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.green
                }
            }
        }

        Column {
            anchors.left: osBox.right
            anchors.leftMargin: 10
            anchors.right: peerIp.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Row {
                width: parent.width
                spacing: 6

                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - (exitBadge.visible ? exitBadge.width + 6 : 0))
                    text: peer.modelData.name
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 2
                    weight: peer.on ? 600 : 500
                    color: peer.on ? Theme.bright : Theme.dim
                }

                Badge {
                    id: exitBadge
                    anchors.verticalCenter: parent.verticalCenter
                    visible: peer.modelData.exitActive || peer.modelData.exitOption
                    text: peer.modelData.exitActive ? "exit node" : "exit"
                    tinted: peer.modelData.exitActive
                    tone: peer.modelData.exitActive ? root.accent : Theme.dim
                }
            }

            BarText {
                width: parent.width
                text: [peer.modelData.os, peer.on ? (peer.modelData.active ? (peer.modelData.direct ? "doğrudan" : peer.modelData.relay ? `relay · ${peer.modelData.relay}` : "") : "") : (peer.modelData.seen ? `son görülme ${peer.modelData.seen}` : "çevrimdışı")].filter(s => s).join("  ·  ")
                elide: Text.ElideRight
                font.pixelSize: root.fs - 4
                weight: 500
                color: peer.on ? Theme.dim : Qt.alpha(Theme.dim, 0.75)
            }
        }

        BarText {
            id: peerIp
            anchors.right: sendBox.visible ? sendBox.left : parent.right
            anchors.rightMargin: (peerMa.containsMouse ? 22 : 0) + (sendBox.visible ? 6 : 10)
            anchors.verticalCenter: parent.verticalCenter
            text: peer.modelData.ip4
            font.family: root.mono
            font.pixelSize: root.fs - 4
            color: peerMa.containsMouse ? Theme.bright : peer.on ? Theme.text : Theme.dim

            Behavior on anchors.rightMargin {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        BarText {
            anchors.right: sendBox.visible ? sendBox.left : parent.right
            anchors.rightMargin: sendBox.visible ? 6 : 10
            anchors.verticalCenter: parent.verticalCenter
            text: Glyph.copy
            font.pixelSize: root.fs - 2
            color: Theme.dim
            opacity: peerMa.containsMouse ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
        }

        MouseArea {
            id: peerMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: TailscaleData.copy(peer.modelData.ip4)
        }

        Rectangle {
            id: sendBox
            visible: peer.canSend
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            radius: 8
            color: sendMa.containsMouse ? Theme.selRaised : Qt.alpha(Theme.selRaised, 0)
            border.width: 1
            border.color: sendMa.containsMouse ? Qt.alpha(Theme.bright, 0.08) : Qt.alpha(Theme.bright, 0)
            scale: sendMa.pressed ? 0.92 : 1

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 110
                    easing.type: Easing.OutCubic
                }
            }

            BarText {
                anchors.centerIn: parent
                text: String.fromCodePoint(0xF048A)
                font.pixelSize: root.fs
                color: sendMa.containsMouse ? Theme.bright : peer.on ? Theme.text : Theme.dim
            }

            MouseArea {
                id: sendMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Panels.popup = "";
                    Quickshell.execDetached(["ecu-taildrop", "send", peer.modelData.name]);
                }
            }
        }
    }

    component Service: Item {
        id: svc

        required property var modelData
        required property int index
        property bool last: false
        readonly property color tone: svc.modelData.code < 0 ? Theme.dim : svc.modelData.reachable ? Theme.green : Theme.hot

        Layout.fillWidth: true
        implicitHeight: 34

        Fill {
            on: svcMa.containsMouse
        }

        Divider {
            visible: !svc.last
            anchors.leftMargin: 28
        }

        Rectangle {
            id: svcDot
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 6
            height: 6
            radius: 3
            color: svc.tone
        }

        BarText {
            id: svcName
            anchors.left: svcDot.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: svc.modelData.name
            font.pixelSize: root.fs - 2
            weight: 600
            color: Theme.bright
        }

        BarText {
            anchors.left: svcName.right
            anchors.leftMargin: 8
            anchors.right: svcVal.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: svc.modelData.host
            elide: Text.ElideRight
            font.pixelSize: root.fs - 4
            weight: 500
            color: Theme.dim
        }

        BarText {
            id: svcVal
            anchors.right: parent.right
            anchors.rightMargin: svcMa.containsMouse ? 30 : 10
            anchors.verticalCenter: parent.verticalCenter
            text: svc.modelData.code < 0 ? "" : svc.modelData.reachable ? `${svc.modelData.ms} ms` : svc.modelData.code ? `HTTP ${svc.modelData.code}` : "yanıt yok"
            font.family: root.mono
            font.pixelSize: root.fs - 4
            color: svc.modelData.reachable ? Theme.text : Theme.hot

            Behavior on anchors.rightMargin {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
        }

        BarText {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: String.fromCodePoint(0xF03CC)
            font.pixelSize: root.fs - 2
            color: Theme.dim
            opacity: svcMa.containsMouse ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
        }

        MouseArea {
            id: svcMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Qt.openUrlExternally(svc.modelData.url)
        }
    }

    component Radio: Item {
        id: radio

        required property var modelData
        required property int index
        property bool last: false
        readonly property bool current: root.exitIndex === radio.index

        Layout.fillWidth: true
        implicitHeight: 34
        opacity: radio.modelData.online ? 1 : 0.5

        Fill {
            on: radioMa.containsMouse && radio.modelData.online
        }

        Divider {
            visible: !radio.last
            anchors.leftMargin: 34
        }

        Rectangle {
            id: radioDot
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            radius: 7
            color: radio.current ? root.accent : "transparent"
            border.width: radio.current ? 0 : 1.5
            border.color: Theme.dim

            Rectangle {
                anchors.centerIn: parent
                width: radio.current ? 6 : 0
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
            anchors.left: radioDot.right
            anchors.leftMargin: 10
            anchors.right: radioSub.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: radio.modelData.name
            elide: Text.ElideRight
            font.pixelSize: root.fs - 2
            weight: radio.current ? 600 : 500
            color: radio.current ? Theme.bright : Theme.text
        }

        BarText {
            id: radioSub
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: radio.modelData.off ? "" : radio.modelData.online ? (radio.modelData.ip4 ?? "") : "çevrimdışı"
            font.family: radio.modelData.online ? root.mono : Theme.family
            font.pixelSize: root.fs - 4
            color: Theme.dim
        }

        MouseArea {
            id: radioMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: radio.modelData.online && !root.ts.busy
            cursorShape: Qt.PointingHandCursor
            onClicked: root.pickExit(radio.modelData)
        }
    }

    component Slider: Rectangle {
        id: seg

        required property var options
        property int index: -1
        signal picked(var option)

        readonly property real cell: (width - 6) / Math.max(1, options.length)

        Layout.fillWidth: true
        implicitHeight: 32
        radius: 9
        color: Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: Theme.edge
        opacity: root.ts.busy ? 0.6 : 1

        Rectangle {
            visible: seg.index >= 0
            x: 3 + seg.index * seg.cell
            y: 3
            width: seg.cell
            height: seg.height - 6
            radius: 7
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
            Behavior on color {
                ColorAnimation {
                    duration: 180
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
                    opacity: opt.modelData.online ? 1 : 0.45

                    Row {
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            visible: !opt.modelData.off
                            anchors.verticalCenter: parent.verticalCenter
                            width: 5
                            height: 5
                            radius: 2.5
                            color: opt.modelData.online ? Theme.green : Theme.dim
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, opt.width - 24)
                            elide: Text.ElideRight
                            text: opt.modelData.name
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
                        enabled: opt.modelData.online && !root.ts.busy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: seg.picked(opt.modelData)
                    }
                }
            }
        }
    }

    component Search: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 9
        color: Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: searchInput.activeFocus ? Qt.alpha(Theme.bright, 0.22) : Theme.edge

        Behavior on border.color {
            ColorAnimation {
                duration: 140
            }
        }

        BarText {
            id: searchGlyph
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: Glyph.search
            font.pixelSize: root.fs - 1
            color: Theme.dim
        }

        TextInput {
            id: searchInput
            anchors.left: searchGlyph.right
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            selectionColor: Theme.text
            selectedTextColor: Theme.ground
            font.family: Theme.family
            font.pixelSize: root.fs - 3
            clip: true
            text: root.query
            onTextChanged: root.query = text
            Keys.onEscapePressed: {
                if (text)
                    text = "";
                else
                    root.close();
            }
        }

        BarText {
            anchors.left: searchInput.left
            anchors.verticalCenter: parent.verticalCenter
            visible: searchInput.text === ""
            text: "Cihaz, IP veya sistem ara"
            font.pixelSize: root.fs - 3
            weight: 500
            color: Qt.alpha(Theme.dim, 0.8)
        }
    }

    component Nav: Rectangle {
        id: nav

        property string glyph
        required property string label
        property bool external: false
        property bool last: false
        signal clicked

        Layout.fillWidth: true
        implicitHeight: 34
        radius: 8
        color: navMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }

        Divider {
            visible: !nav.last
            anchors.leftMargin: 38
        }

        Rectangle {
            id: navIcon
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: 6
            color: Theme.selRaised

            BarText {
                anchors.centerIn: parent
                text: nav.glyph
                font.pixelSize: root.fs - 2
                color: Theme.text
            }
        }

        BarText {
            anchors.left: navIcon.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: nav.label
            font.pixelSize: root.fs - 2
            weight: 520
            color: Theme.text
        }

        BarText {
            anchors.right: parent.right
            anchors.rightMargin: navMa.containsMouse ? 8 : 10
            anchors.verticalCenter: parent.verticalCenter
            text: nav.external ? String.fromCodePoint(0xF03CC) : Glyph.chevronRight
            font.pixelSize: root.fs - 1
            color: navMa.containsMouse ? Theme.text : Theme.dim

            Behavior on anchors.rightMargin {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
        }

        MouseArea {
            id: navMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }

    component Button: Rectangle {
        id: btn

        property string kind: "primary"
        property string text: ""
        property string hint: ""
        property string glyph: ""
        signal clicked

        readonly property bool hot: btnMa.containsMouse && btn.enabled
        readonly property color ink: btn.kind === "primary" ? Theme.ground : btn.kind === "danger" ? Theme.hot : btn.hot ? Theme.hot : Theme.text

        implicitHeight: 36
        radius: 10
        opacity: btn.enabled ? 1 : 0.5
        scale: btnMa.pressed ? 0.97 : 1
        color: btn.kind === "primary" ? (btnMa.pressed ? Qt.darker(root.accent, 1.2) : btn.hot ? Qt.darker(root.accent, 1.08) : root.accent) : btn.kind === "danger" ? Qt.alpha(Theme.hot, btn.hot ? 0.18 : 0.1) : btn.hot ? Qt.alpha(Theme.hot, 0.08) : Theme.hoverRaised
        border.width: btn.kind === "primary" ? 0 : 1
        border.color: btn.kind === "danger" ? Qt.alpha(Theme.hot, btn.hot ? 0.4 : 0.26) : btn.hot ? Qt.alpha(Theme.hot, 0.26) : Theme.edge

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
        Behavior on scale {
            NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
            }
        }

        Row {
            anchors.centerIn: parent
            spacing: 7

            BarText {
                visible: btn.glyph !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: btn.glyph
                font.pixelSize: root.fs - 1
                color: btn.ink

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
            }

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: btn.text
                font.pixelSize: root.fs - 2
                weight: btn.kind === "primary" ? 680 : 600
                color: btn.ink

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
            }

            BarText {
                visible: btn.hint !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: `·  ${btn.hint}`
                font.pixelSize: root.fs - 4
                weight: 550
                color: Qt.alpha(btn.ink, 0.65)
            }
        }

        MouseArea {
            id: btnMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    component Notice: Rectangle {
        Layout.fillWidth: true
        visible: root.ts.status !== ""
        implicitHeight: noticeText.implicitHeight + 14
        radius: 9
        color: root.ts.statusError ? Qt.alpha(Theme.hot, 0.12) : Qt.alpha(Theme.green, 0.1)
        border.width: 1
        border.color: root.ts.statusError ? Qt.alpha(Theme.hot, 0.3) : Qt.alpha(Theme.green, 0.25)

        BarText {
            id: noticeText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            text: `${root.ts.statusError ? Glyph.warn : String.fromCodePoint(0xF012C)}  ${root.ts.status}`
            wrapMode: Text.Wrap
            font.pixelSize: root.fs - 3
            weight: 540
            color: root.ts.statusError ? Theme.hot : Theme.green
        }
    }
}
