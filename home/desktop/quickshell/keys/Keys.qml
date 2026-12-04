import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.common

PanelWindow {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight

    readonly property var order: ["Masaüstü", "Uygulamalar", "Pencereler", "Çalışma alanları", "Ekran görüntüsü", "Oturum", "Ses ve medya"]

    readonly property var icons: ({
            "Masaüstü": 0xF0379,
            "Uygulamalar": 0xF003B,
            "Pencereler": 0xF05B2,
            "Çalışma alanları": 0xF0570,
            "Ekran görüntüsü": 0xF0100,
            "Oturum": 0xF0425,
            "Ses ve medya": 0xF075A
        })

    property var groups: []
    property string query: ""
    property bool shown: false
    property string category: "all"
    property int cur: 0
    property Item curRow: null
    property bool intro: true
    property point pointer: Qt.point(-1, -1)
    property var rowItems: []
    property int tick: 0

    readonly property var names: ({
            "Super_L": "",
            "RETURN": "Enter",
            "ESCAPE": "Esc",
            "SPACE": "Space",
            "TAB": "Tab",
            "LEFT": "←",
            "RIGHT": "→",
            "UP": "↑",
            "DOWN": "↓",
            "Print": "PrtSc",
            "mouse:272": "Sol tık",
            "mouse:273": "Sağ tık",
            "mouse:276": "Fare yan tuşu",
            "mouse:277": "Fare yan tuşu",
            "mouse_down": "Tekerlek ↓",
            "mouse_up": "Tekerlek ↑",
            "XF86AudioRaiseVolume": "Ses +",
            "XF86AudioLowerVolume": "Ses −",
            "XF86AudioMute": "Sessiz",
            "XF86AudioMicMute": "Mikrofon",
            "XF86AudioPlay": "Oynat",
            "XF86AudioPause": "Duraklat",
            "XF86AudioNext": "Sonraki",
            "XF86AudioPrev": "Önceki"
        })

    readonly property var faces: ({
            "Super": ["⌘", "Super"],
            "Shift": ["⇧", "Shift"],
            "Ctrl": ["⌃", "Ctrl"],
            "Alt": ["⌥", "Alt"],
            "Enter": ["↵", "Enter"],
            "Tab": ["⇥", "Tab"],
            "Esc": ["", "Esc"],
            "Space": ["", "Space"],
            "PrtSc": ["", "PrtSc"],
            "Sol tık": [String.fromCodePoint(0xF037D), "Sol tık"],
            "Sağ tık": [String.fromCodePoint(0xF037D), "Sağ tık"],
            "Fare yan tuşu": [String.fromCodePoint(0xF037D), "Yan tuş"],
            "Tekerlek ↓": [String.fromCodePoint(0xF037D), "Tekerlek ↓"],
            "Tekerlek ↑": [String.fromCodePoint(0xF037D), "Tekerlek ↑"],
            "Ses +": [Glyph.volHigh, "Ses +"],
            "Ses −": [Glyph.volLow, "Ses −"],
            "Sessiz": [Glyph.volOff, "Sessiz"],
            "Mikrofon": [Glyph.micOff, "Mikrofon"],
            "Oynat": [Glyph.play, "Oynat"],
            "Duraklat": [Glyph.pause, "Duraklat"],
            "Sonraki": [String.fromCodePoint(0xF04AD), "Sonraki"],
            "Önceki": [String.fromCodePoint(0xF04AE), "Önceki"]
        })

    function mods(mask: int): var {
        const out = [];
        if (mask & 64)
            out.push("Super");
        if (mask & 4)
            out.push("Ctrl");
        if (mask & 8)
            out.push("Alt");
        if (mask & 1)
            out.push("Shift");
        return out;
    }

    function keyName(k: string): string {
        if (k in root.names)
            return root.names[k];
        return k.length === 1 ? k.toUpperCase() : k;
    }

    function combos(binds: var): var {
        const byMods = new Map();
        for (const b of binds) {
            const m = root.mods(b.modmask).join("+");
            if (!byMods.has(m))
                byMods.set(m, []);
            const name = root.keyName(b.key);
            if (!byMods.get(m).includes(name))
                byMods.get(m).push(name);
        }
        const out = [];
        for (const [m, keys] of byMods) {
            const head = m ? m.split("+") : [];
            if (keys.length > 5)
                out.push(head.concat([`${keys[0]} … ${keys[keys.length - 1]}`]));
            else if (keys.length > 2 && keys.every(k => k.length === 1))
                out.push(head.concat([keys.join(" ")]));
            else
                for (const k of keys)
                    out.push(k ? head.concat([k]) : head);
        }
        return out;
    }

    function build(json: string): void {
        let binds = [];
        try {
            binds = JSON.parse(json).filter(b => b.has_description);
        } catch (e) {
            console.warn(`keys: ${e}`);
        }
        const cats = new Map();
        for (const b of binds) {
            const at = b.description.indexOf(": ");
            const cat = at > 0 ? b.description.slice(0, at) : "Diğer";
            const what = at > 0 ? b.description.slice(at + 2) : b.description;
            if (!cats.has(cat))
                cats.set(cat, new Map());
            const rows = cats.get(cat);
            if (!rows.has(what))
                rows.set(what, []);
            rows.get(what).push(b);
        }
        const out = [];
        const names = [...cats.keys()].sort((a, b) => {
            const ia = root.order.indexOf(a), ib = root.order.indexOf(b);
            return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib);
        });
        for (const cat of names)
            out.push({
                name: cat,
                rows: [...cats.get(cat)].map(([what, bs]) => ({
                            what,
                            combos: root.combos(bs)
                        }))
            });
        root.groups = out;
        settle.restart();
    }

    function matches(row: var): bool {
        const q = root.query.trim().toLocaleLowerCase("tr");
        if (!q)
            return true;
        const hay = (row.what + " " + row.combos.map(c => c.join(" ")).join(" ")).toLocaleLowerCase("tr");
        return q.split(/\s+/).every(w => hay.includes(w));
    }

    function marked(text: string): string {
        const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        const words = root.query.trim().toLocaleLowerCase("tr").split(/\s+/).filter(w => w !== "");
        const low = text.toLocaleLowerCase("tr");
        if (!words.length || low.length !== text.length)
            return esc(text);
        const hit = new Array(text.length).fill(false);
        for (const w of words) {
            let at = low.indexOf(w);
            while (at >= 0) {
                for (let i = 0; i < w.length; i++)
                    hit[at + i] = true;
                at = low.indexOf(w, at + w.length);
            }
        }
        let out = "";
        let open = false;
        for (let i = 0; i < text.length; i++) {
            if (hit[i] !== open) {
                out += hit[i] ? `<font color="${Theme.bright}"><b>` : "</b></font>";
                open = hit[i];
            }
            out += esc(text[i]);
        }
        return open ? out + "</b></font>" : out;
    }

    function pieces(part: string): var {
        const ends = part.split(" … ");
        if (ends.length === 2)
            return [ends[0], "…", ends[1]];
        const toks = part.split(" ");
        if (toks.length > 1 && toks.every(t => t.length === 1))
            return toks;
        return [part];
    }

    readonly property bool searching: root.query.trim() !== ""

    readonly property int total: root.groups.reduce((n, g) => n + g.rows.length, 0)

    readonly property var shelf: [["all", "Tüm kısayollar", 0xF030C, root.total]].concat(root.groups.map(g => [g.name, g.name, root.icons[g.name] ?? 0xF01D8, g.rows.length]))

    readonly property var shownGroups: root.groups.filter(g => root.searching || root.category === "all" || g.name === root.category).map(g => ({
                name: g.name,
                rows: g.rows.filter(r => root.matches(r))
            })).filter(g => g.rows.length > 0)

    readonly property var starts: {
        const out = [];
        let n = 0;
        for (const g of root.shownGroups) {
            out.push(n);
            n += g.rows.length;
        }
        return out;
    }

    readonly property int count: root.shownGroups.reduce((n, g) => n + g.rows.length, 0)

    readonly property string title: root.searching ? "Arama sonuçları" : root.category === "all" ? "Tüm kısayollar" : root.category

    readonly property int lanes: root.shownGroups.length > 1 && content.width > 720 ? 2 : 1

    readonly property var split: {
        const gs = root.shownGroups;
        if (root.lanes < 2)
            return [gs.map((g, i) => i), []];
        const w = gs.map(g => g.rows.reduce((s, r) => s + r.combos.length, 0) + 2.4);
        const sum = w.reduce((a, b) => a + b, 0);
        let best = 1, bestCost = Infinity, acc = 0;
        for (let k = 1; k < gs.length; k++) {
            acc += w[k - 1];
            const cost = Math.max(acc, sum - acc);
            if (cost < bestCost) {
                bestCost = cost;
                best = k;
            }
        }
        return [gs.slice(0, best).map((g, i) => i), gs.slice(best).map((g, i) => i + best)];
    }

    function step(by: int): void {
        if (root.count === 0)
            return;
        root.cur = Math.max(0, Math.min(root.count - 1, root.cur + by));
    }

    function pickCategory(id: string): void {
        search.text = "";
        root.category = id;
        root.cur = 0;
        flick.contentY = 0;
    }

    function stepCategory(by: int): void {
        const i = root.shelf.findIndex(s => s[0] === root.category);
        root.pickCategory(root.shelf[(i + by + root.shelf.length) % root.shelf.length][0]);
    }

    function relink(): void {
        root.curRow = root.rowItems.find(r => r.flat === root.cur) ?? null;
        root.tick++;
    }

    onShownGroupsChanged: root.cur = 0
    onCurChanged: Qt.callLater(root.relink)

    screen: Quickshell.screens.find(s => s.name === Panels.keysScreen) ?? Quickshell.screens[0]

    WlrLayershell.namespace: "ecu-keys"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: Qt.alpha(Theme.ground, 0.45)

    Component.onCompleted: {
        reader.running = true;
        search.forceActiveFocus();
        root.shown = true;
    }

    Process {
        id: reader

        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.build(text)
        }
    }

    Timer {
        id: settle
        interval: 900
        onTriggered: {
            root.intro = false;
            root.tick++;
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Panels.keysOpen = false
    }

    Item {
        id: panel

        anchors.centerIn: parent
        width: Math.min(parent.width - 160, 1100)
        height: Math.min(parent.height - 100, 860)
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.97

        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutQuint
            }
        }

        Repeater {
            model: 4

            Rectangle {
                required property int index
                anchors.fill: parent
                anchors.margins: -(index + 1) * 5
                anchors.topMargin: -(index + 1) * 3
                radius: 14 + (index + 1) * 5
                color: "transparent"
                border.width: 6
                border.color: Qt.alpha("#000000", 0.07 - index * 0.015)
            }
        }

        Surface {
            anchors.fill: parent
            radius: 14
        }

        MouseArea {
            anchors.fill: parent
            onClicked: search.forceActiveFocus()
        }

        Item {
            id: side

            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                margins: 1
            }
            width: 222

            Item {
                anchors.fill: parent
                clip: true

                Rectangle {
                    width: parent.width + radius
                    height: parent.height
                    radius: 13
                    color: Qt.alpha(Theme.ground, 0.42)
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 1
                color: Theme.edge
            }

            Rectangle {
                id: closeDot
                anchors {
                    left: parent.left
                    top: parent.top
                    leftMargin: 18
                    topMargin: 19
                }
                width: 13
                height: 13
                radius: 6.5
                color: closeMa.containsMouse ? Theme.hot : Theme.selRaised
                border.width: 1
                border.color: Qt.alpha("#000000", 0.25)

                BarText {
                    anchors.centerIn: parent
                    visible: closeMa.containsMouse
                    text: Glyph.close
                    font.pixelSize: 9
                    color: Qt.alpha("#000000", 0.6)
                }

                MouseArea {
                    id: closeMa
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    onClicked: Panels.keysOpen = false
                }
            }

            ColumnLayout {
                anchors {
                    top: closeDot.bottom
                    topMargin: 22
                    left: parent.left
                    right: parent.right
                    leftMargin: 10
                    rightMargin: 10
                }
                spacing: 1

                BarText {
                    Layout.leftMargin: 8
                    Layout.bottomMargin: 6
                    text: "KATEGORİLER"
                    font.pixelSize: 10
                    font.letterSpacing: 0.8
                    weight: 600
                    color: Qt.alpha(Theme.dim, 0.85)
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: shelfCol.implicitHeight

                    Rectangle {
                        id: shelfSel

                        readonly property Item target: shelfRep.itemAt(Math.max(0, root.shelf.findIndex(s => s[0] === root.category))) ?? null

                        x: 0
                        y: target?.y ?? 0
                        width: parent.width
                        height: 30
                        radius: 7
                        visible: !!target
                        opacity: root.searching ? 0 : 1
                        color: Theme.selRaised
                        border.width: 1
                        border.color: Qt.alpha(Theme.bright, 0.05)

                        Behavior on y {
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
                        id: shelfCol
                        width: parent.width
                        spacing: 1

                        Repeater {
                            id: shelfRep
                            model: root.shelf

                            delegate: SideRow {
                                required property var modelData

                                width: shelfCol.width
                                glyph: String.fromCodePoint(modelData[2])
                                label: modelData[1]
                                trail: String(modelData[3])
                                on: !root.searching && root.category === modelData[0]
                                onClicked: {
                                    root.pickCategory(modelData[0]);
                                    search.forceActiveFocus();
                                }
                            }
                        }
                    }
                }
            }

            Column {
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    leftMargin: 18
                    rightMargin: 18
                    bottomMargin: 18
                }
                spacing: 10

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.edge
                }

                Row {
                    spacing: 10

                    BarText {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -4
                        text: root.total
                        font.pixelSize: 40
                        font.letterSpacing: -1.6
                        weight: 300
                        color: Theme.bright
                    }

                    Column {
                        anchors.bottom: parent.bottom
                        spacing: 2

                        BarText {
                            text: "KISAYOL"
                            font.pixelSize: 10
                            font.letterSpacing: 0.8
                            weight: 600
                            color: Theme.dim
                        }
                        BarText {
                            text: `${root.groups.length} kategoride`
                            font.pixelSize: root.fs - 3
                            weight: 480
                            color: Qt.alpha(Theme.dim, 0.8)
                        }
                    }
                }
            }
        }

        Item {
            id: toolbar

            anchors {
                top: parent.top
                left: side.right
                right: parent.right
            }
            height: 56

            Column {
                anchors {
                    left: parent.left
                    leftMargin: 22
                    verticalCenter: parent.verticalCenter
                }
                spacing: 1

                BarText {
                    text: root.title
                    font.pixelSize: root.fs + 2
                    font.letterSpacing: -0.2
                    weight: 680
                    color: Theme.bright
                }
                BarText {
                    text: root.searching ? `“${root.query.trim()}” için ${root.count} sonuç` : `${root.count} kısayol`
                    font.pixelSize: root.fs - 3
                    weight: 480
                    color: Theme.dim
                }
            }

            Rectangle {
                id: searchField

                anchors {
                    right: parent.right
                    rightMargin: 16
                    verticalCenter: parent.verticalCenter
                }
                width: 260
                height: 30
                radius: 8
                color: Theme.ground
                border.width: search.activeFocus ? 2 : 1
                border.color: search.activeFocus ? Qt.alpha(Theme.bright, 0.35) : Theme.edge

                Behavior on border.color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                BarText {
                    id: lens
                    anchors {
                        left: parent.left
                        leftMargin: 9
                        verticalCenter: parent.verticalCenter
                    }
                    text: Glyph.search
                    font.pixelSize: 14
                    color: Theme.dim
                }

                TextInput {
                    id: search

                    anchors {
                        left: lens.right
                        leftMargin: 6
                        right: clear.left
                        rightMargin: 6
                        verticalCenter: parent.verticalCenter
                    }
                    color: Theme.bright
                    selectionColor: Qt.alpha(Theme.bright, 0.4)
                    selectedTextColor: Theme.bright
                    font.family: "Inter Variable"
                    font.variableAxes: ({
                            wght: 480
                        })
                    font.pixelSize: root.fs - 1
                    clip: true
                    onTextChanged: root.query = text

                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) {
                            if (search.text)
                                search.text = "";
                            else
                                Panels.keysOpen = false;
                        } else if (e.key === Qt.Key_Down) {
                            root.step(1);
                        } else if (e.key === Qt.Key_Up) {
                            root.step(-1);
                        } else if (e.key === Qt.Key_PageDown) {
                            root.step(6);
                        } else if (e.key === Qt.Key_PageUp) {
                            root.step(-6);
                        } else if (e.key === Qt.Key_Tab) {
                            root.stepCategory(1);
                        } else if (e.key === Qt.Key_Backtab) {
                            root.stepCategory(-1);
                        } else
                            return;
                        e.accepted = true;
                    }

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "İşlem ya da tuş ara"
                        font.pixelSize: root.fs - 1
                        weight: 450
                        color: Theme.dim
                    }
                }

                Rectangle {
                    id: clear
                    anchors {
                        right: parent.right
                        rightMargin: 7
                        verticalCenter: parent.verticalCenter
                    }
                    visible: search.text !== ""
                    width: visible ? 15 : 0
                    height: 15
                    radius: 7.5
                    color: Theme.dim

                    BarText {
                        anchors.centerIn: parent
                        text: Glyph.close
                        font.pixelSize: 9
                        color: Theme.ground
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -3
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            search.text = "";
                            search.forceActiveFocus();
                        }
                    }
                }
            }

            Rectangle {
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                }
                height: 1
                color: Theme.edge
            }
        }

        Item {
            id: content

            anchors {
                top: toolbar.bottom
                left: side.right
                right: parent.right
                bottom: status.top
            }
            clip: true

            Flickable {
                id: flick

                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                contentHeight: lanesRow.implicitHeight + 40
                boundsBehavior: Flickable.StopAtBounds

                Behavior on contentY {
                    id: follow
                    enabled: false
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Item {
                    id: sheet

                    y: 18
                    width: flick.width
                    height: lanesRow.implicitHeight

                    Row {
                        id: lanesRow

                        width: parent.width
                        spacing: 18

                        Repeater {
                            model: root.lanes

                            delegate: Column {
                                id: lane

                                required property int index

                                width: (lanesRow.width - lanesRow.spacing * (root.lanes - 1)) / root.lanes
                                spacing: 20

                                Repeater {
                                    model: root.split[lane.index]

                                    delegate: GroupCard {
                                        required property int modelData

                                        width: lane.width
                                        group: root.shownGroups[modelData] ?? ({ name: "", rows: [] })
                                        start: root.starts[modelData] ?? 0
                                        order: modelData
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: glide

                        readonly property point at: {
                            sheet.width;
                            sheet.height;
                            root.tick;
                            return root.curRow ? root.curRow.mapToItem(sheet, 0, 0) : Qt.point(0, 0);
                        }

                        visible: !!root.curRow && root.count > 0
                        x: at.x + 5
                        y: at.y + 3
                        width: (root.curRow?.width ?? 0) - 10
                        height: (root.curRow?.height ?? 0) - 6
                        radius: 8
                        color: Qt.alpha(Theme.bright, 0.075)
                        border.width: 1
                        border.color: Qt.alpha(Theme.bright, 0.07)

                        onYChanged: {
                            if (root.intro)
                                return;
                            const top = y + sheet.y - 12;
                            const bottom = y + sheet.y + height + 12;
                            follow.enabled = true;
                            if (top < flick.contentY)
                                flick.contentY = Math.max(0, top);
                            else if (bottom > flick.contentY + flick.height)
                                flick.contentY = Math.min(flick.contentHeight - flick.height, bottom - flick.height);
                            follow.enabled = false;
                        }

                        Behavior on x {
                            enabled: !root.intro
                            NumberAnimation {
                                duration: 170
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on y {
                            enabled: !root.intro
                            NumberAnimation {
                                duration: 170
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on width {
                            NumberAnimation {
                                duration: 170
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on height {
                            NumberAnimation {
                                duration: 170
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                visible: root.groups.length > 0 && root.count === 0
                spacing: 8

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Glyph.search
                    font.pixelSize: 30
                    color: Qt.alpha(Theme.dim, 0.6)
                }
                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Sonuç yok"
                    font.pixelSize: root.fs + 1
                    weight: 650
                    color: Theme.text
                }
                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `“${root.query.trim()}” ile eşleşen kısayol bulunamadı.`
                    font.pixelSize: root.fs - 3
                    weight: root.wt
                    color: Theme.dim
                }
            }
        }

        Item {
            id: status

            anchors {
                left: side.right
                right: parent.right
                bottom: parent.bottom
            }
            height: 36

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: Theme.edge
            }

            Row {
                anchors {
                    left: parent.left
                    leftMargin: 20
                    verticalCenter: parent.verticalCenter
                }
                spacing: 16

                Hint {
                    caps: ["↑", "↓"]
                    label: "Gezin"
                }
                Hint {
                    caps: ["⇥ Tab"]
                    label: "Kategori"
                }
                Hint {
                    caps: ["Esc"]
                    label: root.searching ? "Temizle" : "Kapat"
                }
            }

            BarText {
                anchors {
                    right: parent.right
                    rightMargin: 20
                    verticalCenter: parent.verticalCenter
                }
                text: "Hyprland'den canlı okunur"
                font.pixelSize: root.fs - 4
                weight: 500
                color: Qt.alpha(Theme.dim, 0.75)
            }
        }
    }

    component SideRow: Item {
        id: srow

        property string glyph
        required property string label
        property string trail
        property bool on: false
        signal clicked

        implicitHeight: 30

        Rectangle {
            anchors.fill: parent
            radius: 7
            color: Theme.hoverRaised
            opacity: srowMa.containsMouse && !srow.on ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
        }

        BarText {
            id: srowGlyph
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            horizontalAlignment: Text.AlignHCenter
            text: srow.glyph
            font.pixelSize: 15
            color: srow.on ? Theme.bright : Theme.dim

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        BarText {
            anchors.left: srowGlyph.right
            anchors.leftMargin: 9
            anchors.right: srowTrail.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: srow.label
            elide: Text.ElideRight
            font.pixelSize: root.fs - 1
            weight: srow.on ? 600 : 500
            color: srow.on ? Theme.bright : Theme.text
        }

        BarText {
            id: srowTrail
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: srow.trail
            font.pixelSize: root.fs - 3
            weight: 520
            color: srow.on ? Theme.text : Qt.alpha(Theme.dim, 0.75)
        }

        MouseArea {
            id: srowMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: srow.clicked()
        }
    }

    component Cap: Item {
        id: cap

        required property string label
        property bool lit: false
        property int size: 22

        readonly property var face: root.faces[cap.label] ?? ["", cap.label]
        readonly property bool wide: cap.face[0] !== "" && cap.face[1] !== ""

        implicitWidth: Math.max(cap.size, capRow.implicitWidth + (cap.wide || cap.label.length > 1 ? 14 : 8))
        implicitHeight: cap.size

        Rectangle {
            anchors.fill: parent
            radius: 5
            color: "#050506"
            border.width: 1
            border.color: cap.lit ? Qt.alpha(Theme.bright, 0.16) : Qt.alpha(Theme.bright, 0.07)

            Behavior on border.color {
                ColorAnimation {
                    duration: 150
                }
            }
        }

        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 1
            }
            height: parent.height - 3
            radius: 4
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: cap.lit ? "#2a2b2f" : "#202124"
                }
                GradientStop {
                    position: 1
                    color: cap.lit ? "#212226" : "#18191b"
                }
            }

            Rectangle {
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    leftMargin: 3
                    rightMargin: 3
                }
                height: 1
                color: Qt.alpha(Theme.bright, cap.lit ? 0.14 : 0.08)
            }
        }

        Row {
            id: capRow
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            spacing: 4

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                visible: cap.face[0] !== ""
                text: cap.face[0]
                font.pixelSize: cap.size <= 18 ? 11 : 12
                weight: 500
                color: cap.lit ? Theme.bright : Theme.text
            }
            BarText {
                anchors.verticalCenter: parent.verticalCenter
                visible: cap.face[1] !== ""
                text: cap.face[1]
                font.pixelSize: cap.size <= 18 ? 10 : (cap.wide ? 11 : 12)
                weight: cap.wide ? 520 : 600
                color: cap.wide ? (cap.lit ? Theme.text : Theme.dim) : (cap.lit ? Theme.bright : Theme.text)
            }
        }
    }

    component Hint: Row {
        id: hint

        property var caps: []
        property string label

        spacing: 4

        Repeater {
            model: hint.caps

            delegate: Cap {
                required property string modelData
                label: modelData
                size: 18
            }
        }

        BarText {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 3
            text: hint.label
            font.pixelSize: root.fs - 4
            weight: 520
            color: Theme.dim
        }
    }

    component GroupCard: Column {
        id: card

        property var group: ({
                name: "",
                rows: []
            })
        property int start: 0
        property int order: 0

        spacing: 8
        opacity: root.intro ? 0 : 1

        transform: Translate {
            id: lift
            y: 0
        }

        Component.onCompleted: {
            if (root.intro)
                enter.start();
        }

        SequentialAnimation {
            id: enter
            PauseAnimation {
                duration: 60 + card.order * 45
            }
            ParallelAnimation {
                NumberAnimation {
                    target: card
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 260
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: lift
                    property: "y"
                    from: 10
                    to: 0
                    duration: 360
                    easing.type: Easing.OutQuint
                }
            }
        }

        Item {
            width: parent.width
            height: 14

            BarText {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: card.group.name.toLocaleUpperCase("tr")
                font.pixelSize: 10
                font.letterSpacing: 0.8
                weight: 620
                color: Theme.dim
            }
            BarText {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: card.group.rows.length
                font.pixelSize: 10
                weight: 560
                color: Qt.alpha(Theme.dim, 0.7)
            }
        }

        Rectangle {
            width: parent.width
            height: rowsCol.implicitHeight + 2
            radius: 12
            color: Qt.alpha(Theme.ground, 0.45)
            border.width: 1
            border.color: Theme.edge

            Column {
                id: rowsCol
                x: 1
                y: 1
                width: parent.width - 2

                Repeater {
                    model: card.group.rows

                    delegate: KeyRow {
                        required property var modelData
                        required property int index

                        width: rowsCol.width
                        entry: modelData
                        flat: card.start + index
                        first: index === 0
                    }
                }
            }
        }
    }

    component KeyRow: Item {
        id: krow

        property var entry: ({
                what: "",
                combos: []
            })
        property int flat: 0
        property bool first: false
        readonly property bool current: root.cur === krow.flat

        implicitHeight: Math.max(38, what.implicitHeight + 18, combosCol.implicitHeight + 16)

        function enlist(): void {
            if (!root.rowItems.includes(krow))
                root.rowItems.push(krow);
            Qt.callLater(root.relink);
        }

        onFlatChanged: krow.enlist()
        Component.onCompleted: krow.enlist()
        Component.onDestruction: {
            const i = root.rowItems.indexOf(krow);
            if (i >= 0)
                root.rowItems.splice(i, 1);
            if (root.curRow === krow)
                root.curRow = null;
        }

        Rectangle {
            visible: !krow.first
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                leftMargin: 14
                rightMargin: 14
            }
            height: 1
            color: Qt.alpha(Theme.edge, 0.8)
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: e => {
                const g = mapToGlobal(e.x, e.y);
                if (Math.abs(g.x - root.pointer.x) + Math.abs(g.y - root.pointer.y) < 3)
                    return;
                const fresh = root.pointer.x >= 0;
                root.pointer = g;
                if (fresh)
                    root.cur = krow.flat;
            }
            onClicked: {
                root.cur = krow.flat;
                search.forceActiveFocus();
            }
        }

        BarText {
            id: what
            anchors {
                left: parent.left
                leftMargin: 15
                right: combosCol.left
                rightMargin: 14
                verticalCenter: parent.verticalCenter
            }
            textFormat: Text.StyledText
            text: root.marked(krow.entry.what)
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: root.fs - 1
            weight: krow.current ? 560 : 480
            color: krow.current ? Theme.bright : Theme.text

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        Column {
            id: combosCol
            anchors {
                right: parent.right
                rightMargin: 13
                verticalCenter: parent.verticalCenter
            }
            spacing: 5

            Repeater {
                model: krow.entry.combos

                delegate: Row {
                    id: combo

                    required property var modelData
                    required property int index

                    anchors.right: parent.right
                    spacing: 4

                    BarText {
                        visible: combo.index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        rightPadding: 4
                        text: "ya da"
                        font.pixelSize: root.fs - 4
                        weight: 480
                        color: Qt.alpha(Theme.dim, 0.75)
                    }

                    Repeater {
                        model: combo.modelData

                        delegate: Row {
                            id: part

                            required property string modelData
                            required property int index

                            spacing: 4

                            BarText {
                                visible: part.index > 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "+"
                                font.pixelSize: root.fs - 4
                                weight: 500
                                color: Qt.alpha(Theme.dim, 0.6)
                            }

                            Repeater {
                                model: root.pieces(part.modelData)

                                delegate: Item {
                                    id: piece

                                    required property string modelData

                                    implicitWidth: piece.modelData === "…" ? dots.implicitWidth : pieceCap.implicitWidth
                                    implicitHeight: 22

                                    BarText {
                                        id: dots
                                        visible: piece.modelData === "…"
                                        anchors.centerIn: parent
                                        text: "…"
                                        font.pixelSize: root.fs - 2
                                        color: Theme.dim
                                    }

                                    Cap {
                                        id: pieceCap
                                        visible: piece.modelData !== "…"
                                        label: piece.modelData
                                        lit: krow.current
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
