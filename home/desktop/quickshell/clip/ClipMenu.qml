import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property int inner: 400 - 2 * 14

    property string query: ""
    property bool confirmWipe: false
    property bool settings: false
    readonly property bool paused: ClipData.config.paused
    property real now: Date.now()

    readonly property var dayOptions: [
        {
            name: "1 gün",
            value: 1
        },
        {
            name: "7 gün",
            value: 7
        },
        {
            name: "30 gün",
            value: 30
        },
        {
            name: "Sınırsız",
            value: 0
        }
    ]
    readonly property var countOptions: [50, 200, 500, 1000].map(n => ({
                name: String(n),
                value: n
            }))

    readonly property string glyphText: String.fromCodePoint(0xF09A8)
    readonly property string glyphLink: String.fromCodePoint(0xF0339)
    readonly property string glyphImage: String.fromCodePoint(0xF0976)
    readonly property string glyphTrash: String.fromCodePoint(0xF0A7A)

    function ago(at: var): string {
        if (!at)
            return "";
        const mins = Math.floor((root.now / 1000 - at) / 60);
        if (mins < 1)
            return "şimdi";
        if (mins < 60)
            return `${mins} dk`;
        if (mins < 1440)
            return `${Math.floor(mins / 60)} sa`;
        return `${Math.floor(mins / 1440)} gün`;
    }

    function isLink(text: string): bool {
        return /^(https?:\/\/|www\.)\S+$/i.test(text.trim());
    }

    function host(text: string): string {
        const m = /^(?:https?:\/\/)?([^\/?#\s]+)/i.exec(text.trim());
        return m ? m[1].replace(/^www\./, "") : "";
    }

    function oneLine(text: string): string {
        return text.replace(/\s+/g, " ").trim().slice(0, 240);
    }

    function meta(item: var): string {
        const when = root.ago(item.at);
        let parts;
        if (item.kind === "image") {
            parts = [item.dims ? item.dims.replace("x", "×") : "", item.size];
        } else if (root.isLink(item.text)) {
            parts = ["Bağlantı", root.host(item.text)];
        } else {
            const lines = item.text.split("\n").length;
            parts = ["Metin", `${item.text.length} karakter`, lines > 1 ? `${lines} satır` : ""];
        }
        return parts.concat([when]).filter(s => s).join("  ·  ");
    }

    function marked(text: string): string {
        const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        const q = root.query.trim().toLocaleLowerCase("tr");
        const low = text.toLocaleLowerCase("tr");
        if (q === "" || low.length !== text.length)
            return esc(text);
        let out = "";
        let from = 0;
        let at = low.indexOf(q);
        while (at >= 0) {
            out += esc(text.slice(from, at)) + `<font color="${root.accent}">${esc(text.slice(at, at + q.length))}</font>`;
            from = at + q.length;
            at = low.indexOf(q, from);
        }
        return out + esc(text.slice(from));
    }

    readonly property var shown: {
        const q = root.query.trim().toLocaleLowerCase("tr");
        if (q === "")
            return ClipData.items;
        return ClipData.items.filter(i => i.kind === "image" ? "görsel resim image".includes(q) || i.ext.includes(q) : i.text.toLocaleLowerCase("tr").includes(q));
    }

    alignRight: true
    contentWidth: 400
    contentHeight: (root.settings ? setPage.implicitHeight : main.implicitHeight) + 28

    Behavior on contentHeight {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    function pick(item: var): void {
        if (!item)
            return;
        ClipData.copy(item.id);
        root.close();
    }

    function focusSearch(): void {
        if (root.settings)
            setKeys.forceActiveFocus();
        else
            search.forceActiveFocus();
    }

    function move(step: int): void {
        if (root.shown.length === 0)
            return;
        list.currentIndex = Math.max(0, Math.min(root.shown.length - 1, list.currentIndex + step));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }

    onVisibleChanged: if (visible) {
        root.query = "";
        search.text = "";
        root.confirmWipe = false;
        root.settings = false;
        root.now = Date.now();
        list.currentIndex = 0;
        ClipData.refresh();
        ClipData.loadConfig();
        Qt.callLater(root.focusSearch);
    }
    Component.onCompleted: {
        ClipData.refresh();
        ClipData.loadConfig();
        Qt.callLater(root.focusSearch);
    }

    onSettingsChanged: {
        root.confirmWipe = false;
        if (settings)
            setKeys.forceActiveFocus();
        else
            Qt.callLater(root.focusSearch);
    }

    onShownChanged: list.currentIndex = Math.min(Math.max(list.currentIndex, 0), root.shown.length - 1)

    Timer {
        interval: 30000
        running: root.visible
        repeat: true
        onTriggered: root.now = Date.now()
    }

    Timer {
        interval: 3000
        running: root.confirmWipe
        onTriggered: root.confirmWipe = false
    }

    Item {
        anchors.fill: parent
        clip: true

        ColumnLayout {
            id: main

            x: root.settings ? -root.contentWidth : 14
            y: 14
            width: root.inner
            spacing: 10
            opacity: root.settings ? 0 : 1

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
                    color: root.paused ? Qt.alpha(Theme.dim, 0.12) : Theme.hoverRaised
                    border.width: 1
                    border.color: root.paused ? Qt.alpha(Theme.dim, 0.35) : Theme.edge

                    BarText {
                        anchors.centerIn: parent
                        text: Glyph.clipboard
                        font.pixelSize: 19
                        color: root.paused ? Theme.dim : Theme.text
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    BarText {
                        Layout.fillWidth: true
                        text: "Pano"
                        font.pixelSize: root.fs + 1
                        weight: 650
                        color: Theme.bright
                    }

                    BarText {
                        Layout.fillWidth: true
                        text: [ClipData.loaded ? `${ClipData.items.length} kayıt` : "Yükleniyor…", ClipData.config.days ? `${ClipData.config.days} gün saklanır` : "Süresiz saklanır"].join("  ·  ")
                        elide: Text.ElideRight
                        font.pixelSize: root.fs - 4
                        weight: 500
                        color: Theme.dim
                    }
                }

                Rectangle {
                    implicitWidth: pillRow.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: root.paused ? Qt.alpha(Theme.dim, 0.12) : Qt.alpha(Theme.green, 0.12)

                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: root.paused ? Theme.dim : Theme.green
                        }

                        BarText {
                            text: root.paused ? "Duraklatıldı" : "Kaydediyor"
                            font.pixelSize: root.fs - 4
                            weight: 600
                            color: root.paused ? Theme.dim : Theme.green
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 30
                    implicitHeight: 30
                    radius: 15
                    color: cogMa.containsMouse ? Theme.selRaised : Qt.alpha(Theme.selRaised, 0)
                    border.width: 1
                    border.color: cogMa.containsMouse ? Theme.edge : Qt.alpha(Theme.edge, 0)

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    BarText {
                        anchors.centerIn: parent
                        text: Glyph.cog
                        font.pixelSize: 15
                        color: cogMa.containsMouse ? Theme.bright : Theme.dim
                    }

                    MouseArea {
                        id: cogMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.settings = true
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 10
                color: Theme.ground
                border.width: search.activeFocus ? 2 : 1
                border.color: search.activeFocus ? Qt.alpha(root.accent, 0.55) : Theme.edge

                Behavior on border.color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                BarText {
                    id: lens
                    anchors.left: parent.left
                    anchors.leftMargin: 11
                    anchors.verticalCenter: parent.verticalCenter
                    text: Glyph.search
                    font.pixelSize: 15
                    color: root.query ? Theme.text : Theme.dim
                }

                TextInput {
                    id: search

                    anchors.left: lens.right
                    anchors.leftMargin: 8
                    anchors.right: searchTail.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.bright
                    selectionColor: Qt.alpha(root.accent, 0.5)
                    selectedTextColor: Theme.bright
                    font.family: "Inter Variable"
                    font.variableAxes: ({
                            wght: 480
                        })
                    font.pixelSize: root.fs - 1
                    clip: true

                    onTextChanged: {
                        root.query = search.text;
                        root.confirmWipe = false;
                        list.currentIndex = 0;
                        list.positionViewAtBeginning();
                    }

                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) {
                            if (search.text !== "")
                                search.text = "";
                            else
                                root.close();
                        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                            root.pick(root.shown[list.currentIndex]);
                        } else if (e.key === Qt.Key_Down) {
                            root.move(1);
                        } else if (e.key === Qt.Key_Up) {
                            root.move(-1);
                        } else if (e.key === Qt.Key_PageDown) {
                            root.move(5);
                        } else if (e.key === Qt.Key_PageUp) {
                            root.move(-5);
                        } else if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) {
                            const item = root.shown[list.currentIndex];
                            if (item)
                                ClipData.remove(item.id);
                        } else {
                            return;
                        }
                        e.accepted = true;
                    }

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "Kopyalananlarda ara"
                        font.pixelSize: root.fs - 1
                        weight: 450
                        color: Theme.dim
                    }
                }

                Item {
                    id: searchTail
                    anchors.right: parent.right
                    anchors.rightMargin: 9
                    anchors.verticalCenter: parent.verticalCenter
                    width: search.text !== "" ? tailRow.implicitWidth : 0
                    height: 18

                    Row {
                        id: tailRow
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text !== ""
                        spacing: 8

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${root.shown.length} sonuç`
                            font.pixelSize: root.fs - 4
                            weight: 520
                            color: Theme.dim
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            radius: 8
                            color: clearMa.containsMouse ? Theme.text : Theme.dim

                            BarText {
                                anchors.centerIn: parent
                                text: Glyph.close
                                font.pixelSize: 10
                                color: Theme.ground
                            }

                            MouseArea {
                                id: clearMa
                                anchors.fill: parent
                                anchors.margins: -3
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    search.text = "";
                                    search.forceActiveFocus();
                                }
                            }
                        }
                    }
                }
            }

            Label {
                Layout.topMargin: 2
                text: root.query.trim() !== "" ? "Sonuçlar" : "Son kopyalananlar"
            }

            Group {
                ColumnLayout {
                    visible: root.shown.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 22
                    Layout.bottomMargin: 22
                    spacing: 6

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim() !== "" ? Glyph.search : Glyph.clipboard
                        font.pixelSize: 28
                        color: Qt.alpha(Theme.dim, 0.6)
                    }

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: !ClipData.loaded ? "Yükleniyor…" : ClipData.items.length === 0 ? "Geçmiş boş" : "Sonuç yok"
                        font.pixelSize: root.fs - 1
                        weight: 650
                        color: Theme.text
                    }

                    BarText {
                        visible: ClipData.loaded
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        Layout.rightMargin: 20
                        horizontalAlignment: Text.AlignHCenter
                        text: ClipData.items.length === 0 ? (root.paused ? "Kayıt duraklatıldı, kopyaladıkların eklenmiyor" : "Kopyaladığın metin ve görseller burada görünür") : `“${root.query.trim()}” ile eşleşen kayıt yok`
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        font.pixelSize: root.fs - 3
                        weight: root.wt
                        color: Theme.dim
                    }
                }

                ListView {
                    id: list

                    visible: root.shown.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, 404)
                    model: root.shown
                    clip: true
                    spacing: 0
                    currentIndex: 0
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationEnabled: false
                    highlightFollowsCurrentItem: false

                    highlight: Rectangle {
                        x: 0
                        y: list.currentItem?.y ?? 0
                        width: list.width
                        height: list.currentItem?.height ?? 0
                        radius: 8
                        color: Theme.selRaised
                        border.width: 1
                        border.color: Qt.alpha(Theme.bright, 0.06)
                        visible: list.count > 0

                        Behavior on y {
                            NumberAnimation {
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on height {
                            NumberAnimation {
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    delegate: Item {
                        id: row

                        required property var modelData
                        required property int index

                        readonly property bool image: row.modelData.kind === "image"
                        readonly property bool link: !row.image && root.isLink(row.modelData.text)
                        readonly property bool current: ListView.isCurrentItem
                        readonly property bool last: row.index === root.shown.length - 1

                        width: ListView.view.width
                        height: row.image ? 52 : 46

                        Rectangle {
                            visible: !row.last && !row.current && list.currentIndex !== row.index + 1
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 60
                            anchors.rightMargin: 10
                            height: 1
                            color: Qt.alpha(Theme.edge, 0.8)
                        }

                        MouseArea {
                            id: ma

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: list.currentIndex = row.index
                            onClicked: root.pick(row.modelData)
                        }

                        Item {
                            id: lead
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 42
                            height: row.image ? 36 : 30

                            Rectangle {
                                visible: !row.image
                                width: 30
                                height: 30
                                radius: 8
                                color: row.current ? Qt.alpha(Theme.bright, 0.08) : Qt.alpha(Theme.bright, 0.04)
                                border.width: 1
                                border.color: Qt.alpha(Theme.edge, 0.9)

                                BarText {
                                    anchors.centerIn: parent
                                    text: row.link ? root.glyphLink : root.glyphText
                                    font.pixelSize: root.fs
                                    color: row.link ? Theme.blue : Theme.dim
                                }
                            }

                            Rectangle {
                                visible: row.image
                                anchors.fill: parent
                                radius: 7
                                color: Theme.ground
                                border.width: 1
                                border.color: Theme.edge
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    source: row.image ? `file://${row.modelData.thumb}` : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: false
                                    sourceSize.width: 84
                                    sourceSize.height: 72
                                }
                            }
                        }

                        Column {
                            anchors.left: lead.right
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: row.current ? tail.width + 14 : 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            BarText {
                                width: parent.width
                                text: row.image ? `${row.modelData.ext.toUpperCase()} görsel` : root.query.trim() !== "" ? root.marked(root.oneLine(row.modelData.text)) : root.oneLine(row.modelData.text)
                                textFormat: !row.image && root.query.trim() !== "" ? Text.StyledText : Text.PlainText
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                font.pixelSize: root.fs - 2
                                weight: row.current ? 560 : 500
                                color: row.current ? Theme.bright : Theme.text
                            }

                            BarText {
                                width: parent.width
                                text: root.meta(row.modelData)
                                elide: Text.ElideRight
                                font.pixelSize: root.fs - 4
                                weight: 500
                                color: Theme.dim
                            }
                        }

                        Row {
                            id: tail
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6
                            opacity: row.current ? 1 : 0
                            visible: opacity > 0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 120
                                }
                            }

                            Keycap {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "↵"
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                radius: 7
                                color: del.containsMouse ? Qt.alpha(Theme.hot, 0.16) : Qt.alpha(Theme.hot, 0)

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 140
                                    }
                                }

                                BarText {
                                    anchors.centerIn: parent
                                    text: root.glyphTrash
                                    font.pixelSize: root.fs - 1
                                    color: del.containsMouse ? Theme.hot : Theme.dim
                                }

                                MouseArea {
                                    id: del
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ClipData.remove(row.modelData.id)
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: list.contentHeight > list.height
                        anchors.right: parent.right
                        anchors.rightMargin: -2
                        y: list.visibleArea.yPosition * list.height
                        width: 3
                        height: Math.max(20, list.visibleArea.heightRatio * list.height)
                        radius: 1.5
                        color: Theme.dim
                        opacity: list.moving ? 0.6 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 300
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 12

                Hint {
                    visible: root.shown.length > 0
                    cap: "↵"
                    label: "Kopyala"
                }

                Hint {
                    visible: root.shown.length > 0
                    cap: "⇧ Del"
                    label: "Sil"
                }

                Hint {
                    cap: "Esc"
                    label: root.query !== "" ? "Vazgeç" : "Kapat"
                }

                Item {
                    Layout.fillWidth: true
                }

                BarText {
                    visible: ClipData.items.length > 0
                    text: root.confirmWipe ? "Emin misin?" : "Geçmişi temizle"
                    font.pixelSize: root.fs - 4
                    weight: root.confirmWipe ? 700 : 620
                    color: wipeMa.containsMouse || root.confirmWipe ? Theme.hot : Qt.alpha(Theme.hot, 0.8)

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    MouseArea {
                        id: wipeMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.confirmWipe) {
                                root.confirmWipe = false;
                                ClipData.wipe();
                            } else {
                                root.confirmWipe = true;
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            id: setPage

            x: root.settings ? 14 : root.contentWidth
            y: 14
            width: root.inner
            spacing: 10
            opacity: root.settings ? 1 : 0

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

            Item {
                id: setKeys
                Keys.onEscapePressed: root.settings = false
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
                            text: "Pano"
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
                        onClicked: root.settings = false
                    }
                }

                BarText {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: "Ayarlar"
                    font.pixelSize: root.fs + 1
                    weight: 680
                    color: Theme.bright
                }
            }

            Label {
                text: "Kayıt süresi"
            }

            Slider {
                options: root.dayOptions
                index: root.dayOptions.findIndex(o => ClipData.config.days === o.value)
                onPicked: o => ClipData.set("days", o.value)
            }

            Label {
                Layout.topMargin: 2
                text: "En fazla kayıt"
            }

            Slider {
                options: root.countOptions
                index: root.countOptions.findIndex(o => ClipData.config.maxItems === o.value)
                onPicked: o => ClipData.set("maxItems", o.value)
            }

            Label {
                Layout.topMargin: 2
                text: "Kayıt"
            }

            Group {
                Option {
                    title: "Görselleri kaydet"
                    detail: "Ekran görüntüleri ve kopyalanan resimler"
                    on: ClipData.config.images
                    onToggled: ClipData.set("images", !ClipData.config.images)
                }

                Option {
                    title: "Kaydı duraklat"
                    detail: "Kopyaladıkların geçmişe eklenmez"
                    on: ClipData.config.paused
                    last: true
                    onToggled: ClipData.set("paused", !ClipData.config.paused)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 8

                BarText {
                    Layout.fillWidth: true
                    text: "Ayarlar hemen uygulanır · varsayılanlar Nix'ten gelir"
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }

                BarText {
                    text: "Varsayılana dön"
                    font.pixelSize: root.fs - 4
                    weight: 650
                    color: resetMa.containsMouse ? Theme.bright : root.accent

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    MouseArea {
                        id: resetMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ClipData.reset()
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

    component Keycap: Rectangle {
        id: cap

        property alias text: capText.text

        implicitWidth: Math.max(18, capText.implicitWidth + 10)
        implicitHeight: 18
        radius: 5
        color: Qt.alpha(Theme.bright, 0.05)
        border.width: 1
        border.color: Theme.edge

        BarText {
            id: capText
            anchors.centerIn: parent
            font.pixelSize: root.fs - 5
            weight: 620
            color: Theme.dim
        }
    }

    component Hint: Row {
        id: hint

        required property string cap
        required property string label

        spacing: 5

        Keycap {
            anchors.verticalCenter: parent.verticalCenter
            text: hint.cap
        }

        BarText {
            anchors.verticalCenter: parent.verticalCenter
            text: hint.label
            font.pixelSize: root.fs - 4
            weight: 520
            color: Qt.alpha(Theme.dim, 0.9)
        }
    }

    component Option: Item {
        id: option

        required property string title
        property string detail: ""
        property bool on: false
        property bool last: false

        signal toggled

        Layout.fillWidth: true
        implicitHeight: 52

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: optMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        Rectangle {
            visible: !option.last
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: 1
            color: Qt.alpha(Theme.edge, 0.8)
        }

        MouseArea {
            id: optMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: option.toggled()
        }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: optToggle.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            BarText {
                width: parent.width
                text: option.title
                elide: Text.ElideRight
                font.pixelSize: root.fs - 2
                weight: 560
                color: Theme.bright
            }

            BarText {
                visible: option.detail !== ""
                width: parent.width
                text: option.detail
                elide: Text.ElideRight
                font.pixelSize: root.fs - 4
                weight: 500
                color: Theme.dim
            }
        }

        Toggle {
            id: optToggle
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            on: option.on
            onToggled: option.toggled()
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
                        color: opt.on ? Theme.bright : segMa.containsMouse ? Theme.text : Theme.dim

                        Behavior on color {
                            ColorAnimation {
                                duration: 140
                            }
                        }
                    }

                    MouseArea {
                        id: segMa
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
