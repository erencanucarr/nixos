import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property int inner: 380 - 2 * 14

    property string page: "main"
    property bool renaming: false
    property string askingFor: ""
    property bool showMac: false

    property string formUuid: ""
    property bool formManual: false

    property var rxHist: []
    property var txHist: []

    readonly property var link: NetData.link
    readonly property bool online: root.link.state?.startsWith("100") ?? false
    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetworks: wifiDevice ? wifiDevice.networks.values.filter(n => n.name).sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength).slice(0, 6) : []

    function typeName(t: string): string {
        return t === "wifi" ? "Wi-Fi" : t === "ethernet" ? "Ethernet" : t || "—";
    }

    function speedName(mbit: string): string {
        const n = Number(mbit);
        if (!n || n < 0)
            return "";
        return n >= 1000 ? `${n / 1000} Gb/s` : `${n} Mb/s`;
    }

    function openIpPage(): void {
        NetData.loadConnections();
        root.loadForm(root.link.uuid ?? (NetData.connections[0]?.uuid ?? ""));
        root.page = "ip";
    }

    function loadForm(uuid: string): void {
        root.formUuid = uuid;
        formReader.command = ["nmcli", "-t", "-g", "ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns", "connection", "show", uuid];
        formReader.running = true;
    }

    function push(list: var, v: real): var {
        const out = list.concat([v]);
        return out.length > 40 ? out.slice(out.length - 40) : out;
    }

    alignRight: true
    contentWidth: 380
    contentHeight: (page === "main" ? main.implicitHeight : ipPage.implicitHeight) + 28

    Behavior on contentHeight {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    onVisibleChanged: NetData.watching = visible
    Component.onCompleted: NetData.watching = visible
    Component.onDestruction: NetData.watching = false

    Connections {
        target: NetData

        function onTxRateChanged(): void {
            root.rxHist = root.push(root.rxHist, NetData.rxRate);
            root.txHist = root.push(root.txHist, NetData.txRate);
        }
    }

    Process {
        id: formReader

        stdout: StdioCollector {
            onStreamFinished: {
                const [method, address, gateway, dns] = text.split("\n");
                root.formManual = method === "manual";
                addressField.text = address ?? "";
                gatewayField.text = gateway ?? "";
                dnsField.text = dns ?? "";
            }
        }
    }

    Item {
        anchors.fill: parent
        clip: true

        ColumnLayout {
            id: main

            x: root.page === "main" ? 14 : -root.contentWidth
            y: 14
            width: root.inner
            spacing: 10
            opacity: root.page === "main" ? 1 : 0

            Behavior on x {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutQuint
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                }
            }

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

                    BarText {
                        anchors.centerIn: parent
                        text: root.link.type === "wifi" ? Glyph.wifi[4] : root.online ? Glyph.wired : Glyph.wiredOff
                        font.pixelSize: 19
                        color: root.online ? Theme.green : Theme.dim
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !root.renaming
                        spacing: 6

                        BarText {
                            Layout.maximumWidth: root.inner - 150
                            text: root.link.name || "Bağlantı yok"
                            elide: Text.ElideRight
                            font.pixelSize: root.fs + 1
                            weight: 650
                            color: Theme.bright
                        }

                        BarText {
                            visible: !!root.link.uuid
                            text: Glyph.pencil
                            font.pixelSize: root.fs - 2
                            color: penMa.containsMouse ? Theme.bright : Qt.alpha(Theme.dim, 0.6)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }

                            MouseArea {
                                id: penMa
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.renaming = true;
                                    renameField.text = root.link.name;
                                    renameField.input.forceActiveFocus();
                                    renameField.input.selectAll();
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }
                    }

                    Field {
                        id: renameField
                        visible: root.renaming
                        implicitHeight: 26
                        onAccepted: {
                            NetData.rename(text);
                            root.renaming = false;
                        }
                        input.Keys.onEscapePressed: root.renaming = false
                    }

                    BarText {
                        Layout.fillWidth: true
                        text: [root.typeName(root.link.type), root.speedName(root.link.speed), root.link.device].filter(s => s).join("  ·  ")
                        elide: Text.ElideRight
                        font.pixelSize: root.fs - 4
                        weight: 500
                        color: Theme.dim
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 4
                    implicitWidth: pillRow.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: root.online ? Qt.alpha(Theme.green, 0.12) : Qt.alpha(Theme.hot, 0.12)

                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: root.online ? Theme.green : Theme.hot

                            SequentialAnimation on opacity {
                                running: root.online && root.visible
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
                            text: root.online ? "Bağlı" : "Bağlantı yok"
                            font.pixelSize: root.fs - 4
                            weight: 600
                            color: root.online ? Theme.green : Theme.hot
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rate {
                    caption: "İndirme"
                    glyph: Glyph.down
                    rate: NetData.rxRate
                    total: NetData.rxTotal
                    hist: root.rxHist
                    tone: Theme.cyan
                }

                Rate {
                    caption: "Yükleme"
                    glyph: Glyph.up
                    rate: NetData.txRate
                    total: NetData.txTotal
                    hist: root.txHist
                    tone: root.accent
                }
            }

            Group {
                Line {
                    label: "IP adresi"
                    value: root.link.ip ?? ""
                    copier: NetData.copy
                }
                Line {
                    label: "Ağ geçidi"
                    value: root.link.gateway ?? ""
                    copier: NetData.copy
                }
                Line {
                    label: "DNS"
                    value: root.link.dns ?? ""
                    copier: NetData.copy
                }
                Line {
                    label: "MAC"
                    value: root.showMac ? (root.link.mac || "—") : "••:••:••:••:••:••"
                    copier: root.showMac ? NetData.copy : null
                    action: root.showMac ? "Gizle" : "Göster"
                    onActed: root.showMac = !root.showMac
                }
                Line {
                    label: "Adres alma · MTU"
                    value: `${root.link.method === "manual" ? "Elle" : "DHCP"} · ${root.link.mtu ?? "—"}`
                }
                Line {
                    label: "Genel IP"
                    value: NetData.publicIpBusy ? "soruluyor…" : NetData.publicIp
                    copier: /^[\d.]+$/.test(NetData.publicIp) ? NetData.copy : null
                    action: NetData.publicIp ? "Yenile" : "Göster"
                    busy: NetData.publicIpBusy
                    onActed: NetData.lookupPublicIp()
                }
                Line {
                    label: "Ping"
                    value: NetData.pingBusy ? "ölçülüyor…" : NetData.ping
                    action: NetData.ping ? "Yenile" : "Ölç"
                    busy: NetData.pingBusy
                    last: true
                    onActed: NetData.measurePing()
                }
            }

            Label {
                text: "DNS sunucusu"
            }

            Slider {
                options: NetData.dnsPresets
                index: NetData.dnsPresets.findIndex(o => NetData.dnsPreset === o.name)
                onPicked: o => NetData.setDns(o.servers)
            }

            RowLayout {
                visible: !!root.wifiDevice
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Label {
                    Layout.fillWidth: true
                    text: "Wi-Fi"
                }

                Toggle {
                    on: Networking.wifiEnabled
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }

            Group {
                visible: !!root.wifiDevice && Networking.wifiEnabled

                BarText {
                    visible: root.wifiNetworks.length === 0
                    Layout.margins: 10
                    text: "Ağ aranıyor…"
                    font.pixelSize: root.fs - 3
                    weight: root.wt
                    color: Theme.dim
                }

                Repeater {
                    model: root.wifiNetworks

                    delegate: ColumnLayout {
                        id: net

                        required property var modelData
                        required property int index
                        readonly property bool open: modelData.security === WifiSecurityType.Open || modelData.security === WifiSecurityType.Owe

                        Layout.fillWidth: true
                        spacing: 0

                        Connections {
                            target: net.modelData

                            function onConnectedChanged(): void {
                                NetData.refresh();
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 8
                            color: netMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }

                            BarText {
                                id: netSignal
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: Glyph.wifi[Math.min(4, Math.floor(net.modelData.signalStrength * 5))]
                                font.pixelSize: root.fs
                                color: net.modelData.connected ? root.accent : Theme.text
                            }

                            BarText {
                                anchors.left: netSignal.right
                                anchors.leftMargin: 10
                                anchors.right: netState.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: net.modelData.name
                                elide: Text.ElideRight
                                font.pixelSize: root.fs - 2
                                weight: net.modelData.connected ? 620 : 500
                                color: net.modelData.connected ? Theme.bright : Theme.text
                            }

                            BarText {
                                id: netState
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: net.modelData.stateChanging ? "bağlanıyor…" : net.modelData.connected ? (netMa.containsMouse ? "Bağlantıyı kes" : String.fromCodePoint(0xF012C)) : net.open ? "" : Glyph.lock
                                font.pixelSize: net.modelData.connected && !netMa.containsMouse ? root.fs : root.fs - 4
                                weight: 550
                                color: net.modelData.connected && !netMa.containsMouse ? root.accent : Theme.dim
                            }

                            MouseArea {
                                id: netMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (net.modelData.connected)
                                        net.modelData.disconnect();
                                    else if (net.modelData.known || net.open)
                                        net.modelData.connect();
                                    else {
                                        root.askingFor = root.askingFor === net.modelData.name ? "" : net.modelData.name;
                                        if (root.askingFor)
                                            psk.input.forceActiveFocus();
                                    }
                                }
                            }
                        }

                        Field {
                            id: psk
                            visible: root.askingFor === net.modelData.name
                            Layout.margins: 6
                            Layout.topMargin: 2
                            implicitHeight: 30
                            secret: true
                            placeholder: "Şifre · Enter ile bağlan"
                            onAccepted: {
                                net.modelData.connectWithPsk(text);
                                text = "";
                                root.askingFor = "";
                            }
                            input.Keys.onEscapePressed: root.askingFor = ""
                        }
                    }
                }
            }

            Notice {}

            Group {
                Nav {
                    glyph: Glyph.cog
                    label: "IP ayarları"
                    onClicked: root.openIpPage()
                }
                Nav {
                    glyph: String.fromCodePoint(0xF0493)
                    label: "Gelişmiş bağlantı düzenleyici"
                    external: true
                    last: true
                    onClicked: {
                        Panels.popup = "";
                        Quickshell.execDetached(["nm-connection-editor"]);
                    }
                }
            }
        }

        ColumnLayout {
            id: ipPage

            x: root.page === "ip" ? 14 : root.contentWidth
            y: 14
            width: root.inner
            spacing: 10
            opacity: root.page === "ip" ? 1 : 0

            Behavior on x {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutQuint
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: backRow.implicitWidth + 16
                    implicitHeight: 26
                    radius: 13
                    color: backMa.containsMouse ? Theme.selRaised : Theme.hoverRaised
                    border.width: 1
                    border.color: Theme.edge

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    Row {
                        id: backRow
                        anchors.centerIn: parent
                        spacing: 4

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Glyph.chevronLeft
                            font.pixelSize: root.fs - 1
                            color: Theme.text
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Ağ"
                            font.pixelSize: root.fs - 3
                            weight: 600
                            color: Theme.text
                        }
                    }

                    MouseArea {
                        id: backMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.page = "main"
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: "IP ayarları"
                    font.pixelSize: root.fs + 1
                    weight: 680
                    color: Theme.bright
                }
            }

            Label {
                text: "Bağlantı"
            }

            Group {
                Repeater {
                    model: NetData.connections

                    delegate: Rectangle {
                        id: conn

                        required property var modelData
                        required property int index
                        readonly property bool current: root.formUuid === modelData.uuid

                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 8
                        color: connMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

                        Behavior on color {
                            ColorAnimation {
                                duration: 140
                            }
                        }

                        Rectangle {
                            id: connDot
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14
                            height: 14
                            radius: 7
                            color: conn.current ? root.accent : "transparent"
                            border.width: conn.current ? 0 : 1.5
                            border.color: Theme.dim

                            Rectangle {
                                anchors.centerIn: parent
                                width: conn.current ? 6 : 0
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
                            anchors.left: connDot.right
                            anchors.leftMargin: 10
                            anchors.right: connType.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: conn.modelData.name
                            elide: Text.ElideRight
                            font.pixelSize: root.fs - 2
                            weight: conn.current ? 600 : 500
                            color: conn.current ? Theme.bright : Theme.text
                        }

                        BarText {
                            id: connType
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: conn.modelData.type === "802-11-wireless" ? "Wi-Fi" : "Ethernet"
                            font.pixelSize: root.fs - 4
                            weight: 500
                            color: Theme.dim
                        }

                        MouseArea {
                            id: connMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.loadForm(conn.modelData.uuid)
                        }
                    }
                }
            }

            Label {
                text: "Adres alma"
            }

            Slider {
                options: [
                    {
                        name: "Otomatik (DHCP)",
                        manual: false
                    },
                    {
                        name: "Elle",
                        manual: true
                    }
                ]
                index: root.formManual ? 1 : 0
                onPicked: o => root.formManual = o.manual
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.formManual
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2

                    Label {
                        Layout.fillWidth: true
                        text: "Adres / önek"
                    }

                    BarText {
                        visible: root.formUuid === root.link.uuid
                        text: "Şimdikini kullan"
                        font.pixelSize: root.fs - 4
                        weight: 600
                        color: useMa.containsMouse ? Theme.bright : root.accent

                        MouseArea {
                            id: useMa
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                addressField.text = (root.link.ip ?? "").split(" | ")[0];
                                gatewayField.text = root.link.gateway ?? "";
                                if (!dnsField.text)
                                    dnsField.text = (root.link.dns ?? "").replace(/, /g, " ");
                            }
                        }
                    }
                }

                Field {
                    id: addressField
                    implicitHeight: 32
                    radius: 8
                    textSize: root.fs - 2
                    placeholder: "192.168.0.50/24"
                }

                Label {
                    Layout.topMargin: 2
                    text: "Ağ geçidi"
                }

                Field {
                    id: gatewayField
                    implicitHeight: 32
                    radius: 8
                    textSize: root.fs - 2
                    placeholder: "192.168.0.1"
                }
            }

            Label {
                text: root.formManual ? "DNS" : "Ek DNS (isteğe bağlı)"
            }

            Field {
                id: dnsField
                implicitHeight: 32
                radius: 8
                textSize: root.fs - 2
                placeholder: "1.1.1.1 1.0.0.1"
            }

            BarText {
                Layout.fillWidth: true
                visible: NetData.status === ""
                text: "Kaydedince bağlantı bir an kopup yeniden kurulur."
                wrapMode: Text.Wrap
                font.pixelSize: root.fs - 4
                weight: root.wt
                color: Theme.dim
            }

            Notice {}

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 10
                opacity: saveMa.enabled ? 1 : 0.45
                color: saveMa.pressed ? Qt.darker(root.accent, 1.15) : saveMa.containsMouse ? Qt.lighter(root.accent, 1.08) : root.accent

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                BarText {
                    anchors.centerIn: parent
                    text: NetData.busy ? "Kaydediliyor…" : "Kaydet"
                    font.pixelSize: root.fs - 2
                    weight: 680
                    color: Theme.ground
                }

                MouseArea {
                    id: saveMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !NetData.busy && root.formUuid !== ""
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NetData.saveIp(root.formUuid, root.formManual, addressField.text, gatewayField.text, dnsField.text)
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

    component Line: Item {
        id: line

        required property string label
        property string value: ""
        property var copier: null
        property string action: ""
        property bool busy: false
        property bool last: false
        readonly property bool copyable: line.copier !== null && line.value !== ""

        signal acted

        Layout.fillWidth: true
        implicitHeight: 32

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: lineMa.containsMouse && line.copyable ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        Rectangle {
            visible: !line.last
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: 1
            color: Qt.alpha(Theme.edge, 0.8)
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
            anchors.right: lineAction.visible ? lineAction.left : parent.right
            anchors.rightMargin: lineAction.visible ? 10 : lineMa.containsMouse && line.copyable ? 32 : 10
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: line.value || "—"
            elide: Text.ElideLeft
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: root.fs - 3
            color: lineMa.containsMouse && line.copyable ? Theme.bright : Theme.text
            opacity: line.busy ? 0.55 : 1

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
            opacity: lineMa.containsMouse && line.copyable && !lineAction.visible ? 1 : 0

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

        BarText {
            id: lineAction
            visible: line.action !== ""
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: line.action
            font.pixelSize: root.fs - 4
            weight: 650
            color: actMa.containsMouse ? Theme.bright : root.accent

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }

            MouseArea {
                id: actMa
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                enabled: !line.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: line.acted()
            }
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

        Rectangle {
            visible: !nav.last
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 38
            anchors.rightMargin: 10
            height: 1
            color: Qt.alpha(Theme.edge, 0.8)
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

    component Slider: Rectangle {
        id: seg

        required property var options
        property int index: -1
        signal picked(var option)

        Layout.fillWidth: true
        implicitHeight: 32
        radius: 9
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

                    BarText {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 8)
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

    component Rate: Rectangle {
        id: rate

        required property string caption
        required property string glyph
        required property real rate
        required property real total
        required property var hist
        required property color tone

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 84
        radius: 12
        color: Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: Theme.edge
        clip: true

        onHistChanged: spark.requestPaint()

        Canvas {
            id: spark
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 1
            height: 38
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const h = rate.hist;
                if (h.length < 2)
                    return;
                const max = Math.max(...h, 1024);
                const step = width / 39;
                const x0 = width - (h.length - 1) * step;
                const yOf = v => height - 2 - (v / max) * (height - 6);
                ctx.beginPath();
                ctx.moveTo(x0, yOf(h[0]));
                for (let i = 1; i < h.length; i++)
                    ctx.lineTo(x0 + i * step, yOf(h[i]));
                ctx.lineWidth = 1.5;
                ctx.strokeStyle = rate.tone;
                ctx.stroke();
                ctx.lineTo(width, height);
                ctx.lineTo(x0, height);
                ctx.closePath();
                const g = ctx.createLinearGradient(0, 0, 0, height);
                g.addColorStop(0, Qt.alpha(rate.tone, 0.22));
                g.addColorStop(1, Qt.alpha(rate.tone, 0));
                ctx.fillStyle = g;
                ctx.fill();
            }
        }

        Column {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 2

            Row {
                spacing: 5

                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: rate.glyph
                    font.pixelSize: root.fs - 3
                    color: rate.tone
                }

                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: rate.caption
                    font.pixelSize: root.fs - 4
                    weight: 600
                    color: Theme.dim
                }
            }

            BarText {
                text: NetData.human(rate.rate, true)
                font.pixelSize: root.fs + 3
                weight: 600
                color: Theme.bright
            }
        }

        BarText {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            text: `Σ ${NetData.human(rate.total, false)}`
            font.pixelSize: root.fs - 5
            weight: 520
            color: Theme.dim
        }
    }

    component Notice: Rectangle {
        Layout.fillWidth: true
        visible: NetData.status !== ""
        implicitHeight: noticeText.implicitHeight + 14
        radius: 9
        color: NetData.statusError ? Qt.alpha(Theme.hot, 0.12) : Qt.alpha(Theme.green, 0.1)
        border.width: 1
        border.color: NetData.statusError ? Qt.alpha(Theme.hot, 0.3) : Qt.alpha(Theme.green, 0.25)

        BarText {
            id: noticeText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            text: `${NetData.statusError ? Glyph.warn : String.fromCodePoint(0xF012C)}  ${NetData.status}`
            wrapMode: Text.Wrap
            font.pixelSize: root.fs - 3
            weight: 540
            color: NetData.statusError ? Theme.hot : Theme.green
        }
    }
}
