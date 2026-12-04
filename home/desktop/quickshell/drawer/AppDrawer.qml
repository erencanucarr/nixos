import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common

PanelWindow {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.warm
    readonly property color onAccent: Theme.ground

    property string query: ""
    property string category: "all"
    property string mode: "icons"
    property var menuApp: null
    property point menuAt

    readonly property var kinds: [
        ["web", "İnternet", 0xF059F, ["Network", "WebBrowser", "Email", "Chat"]],
        ["dev", "Geliştirme", 0xF0169, ["Development", "IDE", "TerminalEmulator"]],
        ["office", "Ofis", 0xF0219, ["Office", "TextEditor", "WordProcessor"]],
        ["media", "Ses ve video", 0xF075A, ["AudioVideo", "Audio", "Video", "Player"]],
        ["graphics", "Grafik", 0xF03D8, ["Graphics", "Photography", "Viewer"]],
        ["game", "Oyunlar", 0xF0297, ["Game"]],
        ["system", "Sistem", 0xF0493, ["System", "Settings", "Monitor", "HardwareSettings", "PackageManager"]],
        ["tools", "Araçlar", 0xF1064, ["Utility", "Accessories", "FileManager", "Archiving", "Calculator", "Education", "Science"]]
    ]

    readonly property var all: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name, "tr"))

    function kindOf(app: var): string {
        const cats = app.categories ?? [];
        return root.kinds.find(k => k[3].some(c => cats.includes(c)))?.[0] ?? "other";
    }

    readonly property var kindById: {
        const out = {};
        for (const a of root.all)
            out[a.id] = root.kindOf(a);
        return out;
    }

    function kindName(app: var): string {
        const k = root.kindById[app?.id];
        return root.kinds.find(x => x[0] === k)?.[1] ?? "Diğer";
    }

    readonly property var running: {
        const out = {};
        for (const t of Hyprland.toplevels.values)
            out[Windows.classOf(t)] = true;
        return out;
    }

    readonly property var shelf: {
        const counts = {};
        for (const a of root.all) {
            const k = root.kindById[a.id];
            counts[k] = (counts[k] ?? 0) + 1;
        }
        const out = [["all", "Tüm Uygulamalar", 0xF003B, root.all.length]];
        for (const k of root.kinds)
            if (counts[k[0]])
                out.push([k[0], k[1], k[2], counts[k[0]]]);
        if (counts.other)
            out.push(["other", "Diğer", 0xF01D8, counts.other]);
        return out;
    }

    readonly property bool searching: root.query.trim() !== ""

    readonly property string title: root.searching ? "Arama Sonuçları" : (root.shelf.find(k => k[0] === root.category)?.[1] ?? "Tüm Uygulamalar")

    function fold(s: string): string {
        return (s ?? "").toLocaleLowerCase("tr").replace(/ı/g, "i").replace(/ş/g, "s").replace(/ğ/g, "g").replace(/ü/g, "u").replace(/ö/g, "o").replace(/ç/g, "c").replace(/[̀-ͯ]/g, "");
    }

    function rank(app: var, q: string): real {
        const name = root.fold(app.name);
        if (name.startsWith(q))
            return 100;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
            return 80;
        if (name.includes(q))
            return 60;
        const rest = root.fold([app.genericName, app.comment, ...(app.keywords ?? [])].join(" "));
        if (rest.split(/[\s,;]+/).some(w => w.startsWith(q)))
            return 40;
        if (rest.includes(q))
            return 25;
        let i = 0;
        for (const c of name)
            if (c === q[i])
                i++;
        return i === q.length ? 10 : 0;
    }

    readonly property var apps: {
        const q = root.fold(root.query.trim());
        if (q === "")
            return root.category === "all" ? root.all : root.all.filter(a => root.kindById[a.id] === root.category);
        return root.all.map(a => [a, q.split(/\s+/).reduce((s, w) => Math.min(s, root.rank(a, w)), 100)]).filter(x => x[1] > 0).sort((x, y) => y[1] - x[1] || DrawerState.score(y[0].id) - DrawerState.score(x[0].id)).map(x => x[0]);
    }

    function marked(name: string, on: bool): string {
        const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        const words = root.fold(root.query.trim()).split(/\s+/).filter(w => w !== "");
        const folded = root.fold(name);
        if (on || !words.length || folded.length !== name.length)
            return esc(name);
        const hit = new Array(name.length).fill(false);
        for (const w of words) {
            const m = new RegExp(`(^|[\\s\\-_.])${w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}`).exec(folded);
            const at = m ? m.index + m[1].length : folded.indexOf(w);
            if (at >= 0) {
                for (let i = 0; i < w.length; i++)
                    hit[at + i] = true;
                continue;
            }
            let j = 0;
            for (let i = 0; i < folded.length && j < w.length; i++)
                if (folded[i] === w[j]) {
                    hit[i] = true;
                    j++;
                }
        }
        let out = "";
        let open = false;
        for (let i = 0; i < name.length; i++) {
            if (hit[i] !== open) {
                out += hit[i] ? `<font color="${root.accent}">` : "</font>";
                open = hit[i];
            }
            out += esc(name[i]);
        }
        return open ? out + "</font>" : out;
    }

    readonly property var favourites: {
        const byId = id => root.all.find(a => a.id === id);
        const pinned = DrawerState.pinned.map(byId).filter(a => !!a);
        const used = root.all.filter(a => !DrawerState.isPinned(a.id) && DrawerState.score(a.id) > 0).sort((a, b) => DrawerState.score(b.id) - DrawerState.score(a.id));
        return pinned.concat(used).slice(0, 6);
    }

    readonly property var view: root.mode === "list" ? list : grid
    readonly property var current: root.apps[root.view.currentIndex] ?? null
    readonly property int openCount: root.apps.filter(a => root.isRunning(a)).length

    function keysOf(app: var): var {
        return [app?.id, app?.startupClass, app?.name].filter(k => !!k).map(k => k.toLowerCase().replace(/\.desktop$/, ""));
    }

    function isRunning(app: var): bool {
        return root.keysOf(app).some(k => root.running[k] === true);
    }

    function iconOf(app: var): string {
        return Quickshell.iconPath(app?.icon ?? "", true) || Quickshell.iconPath("application-x-executable", true) || "";
    }

    function subtitleOf(app: var): string {
        const g = app?.genericName ?? "";
        return g && g !== app?.name ? g : (app?.comment ?? "");
    }

    function launch(app: var, fresh: bool): void {
        if (!app)
            return;
        const win = fresh ? null : Windows.forKeys(root.keysOf(app));
        if (win)
            Windows.focus(win);
        else {
            app.execute();
            DrawerState.launched(app.id);
        }
        Panels.drawerOpen = false;
    }

    function openMenu(app: var, at: point): void {
        root.menuApp = app;
        root.menuAt = at;
    }

    function stepCategory(by: int): void {
        const i = root.shelf.findIndex(s => s[0] === root.category);
        root.pickCategory(root.shelf[(i + by + root.shelf.length) % root.shelf.length][0]);
    }

    function pickCategory(id: string): void {
        search.text = "";
        root.category = id;
        grid.currentIndex = 0;
        list.currentIndex = 0;
        grid.positionViewAtBeginning();
        list.positionViewAtBeginning();
    }

    function setMode(m: string): void {
        const i = root.view.currentIndex;
        root.mode = m;
        root.view.currentIndex = i;
    }

    screen: Quickshell.screens.find(s => s.name === Panels.drawerScreen) ?? Quickshell.screens[0]

    WlrLayershell.namespace: "ecu-drawer"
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

    property bool shown: false

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        search.forceActiveFocus();
        root.shown = true;
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Panels.drawerOpen = false
    }

    Item {
        id: panel

        anchors.centerIn: parent
        width: Math.min(parent.width - 160, 940)
        height: Math.min(parent.height - 140, 620)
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
                duration: 240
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
            id: frame
            anchors.fill: parent
            radius: 14
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: root.menuApp = null
        }

        Item {
            id: side

            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                margins: 1
            }
            width: 214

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
                    onClicked: Panels.drawerOpen = false
                }
            }

            Flickable {
                anchors {
                    top: closeDot.bottom
                    topMargin: 18
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    leftMargin: 10
                    rightMargin: 10
                    bottomMargin: 10
                }
                contentHeight: sideCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ColumnLayout {
                    id: sideCol
                    width: parent.width
                    spacing: 1

                    SideHeader {
                        visible: root.favourites.length > 0
                        text: "Sık Kullanılanlar"
                    }

                    Repeater {
                        model: root.favourites

                        delegate: SideRow {
                            required property var modelData
                            required property int index

                            icon: root.iconOf(modelData)
                            label: modelData?.name ?? ""
                            trail: `⌥${index + 1}`
                            dot: root.isRunning(modelData)
                            onClicked: e => {
                                if (e.button === Qt.RightButton)
                                    root.openMenu(modelData, mapToItem(null, e.x, e.y));
                                else
                                    root.launch(modelData, e.button === Qt.MiddleButton);
                            }
                        }
                    }

                    SideHeader {
                        Layout.topMargin: root.favourites.length > 0 ? 14 : 0
                        text: "Kategoriler"
                    }

                    Repeater {
                        model: root.shelf

                        delegate: SideRow {
                            required property var modelData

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

        Item {
            id: toolbar

            anchors {
                top: parent.top
                left: side.right
                right: parent.right
            }
            height: 52

            Column {
                anchors {
                    left: parent.left
                    leftMargin: 20
                    verticalCenter: parent.verticalCenter
                }
                spacing: 0

                BarText {
                    text: root.title
                    font.pixelSize: root.fs + 1
                    weight: 680
                    color: Theme.bright
                }
            }

            Row {
                anchors {
                    right: searchField.left
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                spacing: 0

                Rectangle {
                    width: 64
                    height: 26
                    radius: 7
                    color: Theme.hoverRaised
                    border.width: 1
                    border.color: Theme.edge

                    Rectangle {
                        x: root.mode === "icons" ? 2 : parent.width / 2
                        y: 2
                        width: parent.width / 2 - 2
                        height: parent.height - 4
                        radius: 5
                        color: Theme.selRaised
                        border.width: 1
                        border.color: Qt.alpha(Theme.bright, 0.08)

                        Behavior on x {
                            NumberAnimation {
                                duration: 160
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Row {
                        anchors.fill: parent

                        Repeater {
                            model: [["icons", 0xF0570], ["list", 0xF0279]]

                            Item {
                                required property var modelData
                                width: 32
                                height: 26

                                BarText {
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(parent.modelData[1])
                                    font.pixelSize: 14
                                    color: root.mode === parent.modelData[0] ? Theme.bright : Theme.dim
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.setMode(parent.modelData[0]);
                                        search.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: searchField

                anchors {
                    right: parent.right
                    rightMargin: 14
                    verticalCenter: parent.verticalCenter
                }
                width: 230
                height: 28
                radius: 8
                color: Theme.ground
                border.width: search.activeFocus ? 2 : 1
                border.color: search.activeFocus ? Qt.alpha(root.accent, 0.55) : Theme.edge

                BarText {
                    id: lens
                    anchors {
                        left: parent.left
                        leftMargin: 9
                        verticalCenter: parent.verticalCenter
                    }
                    text: Glyph.search
                    font.pixelSize: 13
                    color: Theme.dim
                }

                TextInput {
                    id: search

                    anchors {
                        left: lens.right
                        leftMargin: 6
                        right: clear.left
                        rightMargin: 4
                        verticalCenter: parent.verticalCenter
                    }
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
                        root.query = text;
                        root.menuApp = null;
                        grid.currentIndex = 0;
                        list.currentIndex = 0;
                    }

                    Keys.onPressed: e => {
                        if (e.modifiers & Qt.AltModifier && e.key >= Qt.Key_1 && e.key <= Qt.Key_6) {
                            root.launch(root.favourites[e.key - Qt.Key_1], false);
                        } else if (e.modifiers & Qt.ControlModifier && e.key === Qt.Key_1) {
                            root.setMode("icons");
                        } else if (e.modifiers & Qt.ControlModifier && e.key === Qt.Key_2) {
                            root.setMode("list");
                        } else if (e.key === Qt.Key_Escape) {
                            if (root.menuApp)
                                root.menuApp = null;
                            else if (search.text)
                                search.text = "";
                            else
                                Panels.drawerOpen = false;
                        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                            root.launch(root.current, (e.modifiers & Qt.ControlModifier) !== 0);
                        } else if (e.key === Qt.Key_Menu) {
                            const it = root.view.currentItem;
                            if (it)
                                root.openMenu(root.current, it.mapToItem(null, it.width / 2, it.height / 2));
                        } else if (e.key === Qt.Key_Tab) {
                            root.stepCategory(1);
                        } else if (e.key === Qt.Key_Backtab) {
                            root.stepCategory(-1);
                        } else if (e.key === Qt.Key_Left && root.mode === "icons") {
                            grid.moveCurrentIndexLeft();
                        } else if (e.key === Qt.Key_Right && root.mode === "icons") {
                            grid.moveCurrentIndexRight();
                        } else if (e.key === Qt.Key_Up) {
                            if (root.mode === "list")
                                list.decrementCurrentIndex();
                            else
                                grid.moveCurrentIndexUp();
                        } else if (e.key === Qt.Key_Down) {
                            if (root.mode === "list")
                                list.incrementCurrentIndex();
                            else
                                grid.moveCurrentIndexDown();
                        } else
                            return;
                        e.accepted = true;
                    }

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "Ara"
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

            GridView {
                id: grid

                visible: root.mode === "icons"
                anchors.fill: parent
                anchors.margins: 12
                model: root.mode === "icons" ? root.apps : []
                cellWidth: Math.floor(width / 6)
                cellHeight: 112
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: 0
                highlightFollowsCurrentItem: false

                highlight: Rectangle {
                    x: (grid.currentItem?.x ?? 0) + (grid.cellWidth - width) / 2
                    y: (grid.currentItem?.y ?? 0) + 4
                    width: 66
                    height: 66
                    radius: 10
                    color: Qt.alpha(Theme.bright, 0.09)
                    border.width: 1
                    border.color: Qt.alpha(Theme.bright, 0.06)
                    visible: grid.count > 0

                    Behavior on x {
                        NumberAnimation {
                            duration: 170
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on y {
                        NumberAnimation {
                            duration: 170
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                delegate: IconCell {
                    required property var modelData
                    required property int index

                    app: modelData
                    cellIndex: index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    current: grid.currentIndex === index
                }
            }

            Item {
                visible: root.mode === "list"
                anchors.fill: parent

                Item {
                    id: cols
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    height: 28

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 14

                        ColHead {
                            width: (cols.width - 14) * 0.5
                            text: "Ad"
                            sorted: true
                        }
                        ColHead {
                            width: (cols.width - 14) * 0.3
                            text: "Tür"
                        }
                        ColHead {
                            width: (cols.width - 14) * 0.2
                            text: "Durum"
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Theme.edge
                    }
                }

                ListView {
                    id: list

                    anchors {
                        top: cols.bottom
                        topMargin: 4
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        leftMargin: 8
                        rightMargin: 8
                    }
                    clip: true
                    model: root.mode === "list" ? root.apps : []
                    boundsBehavior: Flickable.StopAtBounds
                    currentIndex: 0
                    highlightFollowsCurrentItem: false

                    highlight: Rectangle {
                        x: 0
                        y: list.currentItem?.y ?? 0
                        width: list.width
                        height: 28
                        radius: 6
                        color: root.accent
                        visible: list.count > 0

                        Behavior on y {
                            NumberAnimation {
                                duration: 140
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    delegate: ListRow {
                        required property var modelData
                        required property int index

                        app: modelData
                        rowIndex: index
                        width: list.width
                        current: list.currentIndex === index
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                visible: root.apps.length === 0
                spacing: 8

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Glyph.search
                    font.pixelSize: 30
                    color: Qt.alpha(Theme.dim, 0.6)
                }

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Sonuç Yok"
                    font.pixelSize: root.fs + 1
                    weight: 650
                    color: Theme.text
                }

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `“${root.query.trim()}” ile eşleşen uygulama bulunamadı.`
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
            height: 30

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: Theme.edge
            }

            BarText {
                anchors.centerIn: parent
                text: `${root.apps.length} uygulama` + (root.openCount ? `, ${root.openCount} açık` : "")
                font.pixelSize: root.fs - 4
                weight: 520
                color: Theme.dim
            }

            Row {
                anchors {
                    right: parent.right
                    rightMargin: 14
                    verticalCenter: parent.verticalCenter
                }
                spacing: 12

                BarText {
                    text: "↵ Aç"
                    font.pixelSize: root.fs - 4
                    weight: 520
                    color: Qt.alpha(Theme.dim, 0.8)
                }
                BarText {
                    text: "⌃↵ Yeni pencere"
                    font.pixelSize: root.fs - 4
                    weight: 520
                    color: Qt.alpha(Theme.dim, 0.8)
                }
                BarText {
                    text: "⌃1 ⌃2 Görünüm"
                    font.pixelSize: root.fs - 4
                    weight: 520
                    color: Qt.alpha(Theme.dim, 0.8)
                }
            }
        }

        Rectangle {
            id: menu

            readonly property var app: root.menuApp
            readonly property var actions: app?.actions ?? []
            readonly property point at: panel.mapFromItem(null, root.menuAt.x, root.menuAt.y)

            visible: !!app
            x: Math.max(6, Math.min(at.x, panel.width - width - 6))
            y: Math.max(6, Math.min(at.y, panel.height - height - 6))
            width: 236
            height: menuBody.implicitHeight + 10
            radius: 9
            color: Qt.lighter(Theme.raised, 1.12)
            border.width: 1
            border.color: Qt.alpha(Theme.bright, 0.12)
            z: 10

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: menuBody

                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 5
                }
                spacing: 0

                MenuRow {
                    label: root.isRunning(menu.app) ? "Yeni Pencere Aç" : "Aç"
                    keys: "⌃↵"
                    onClicked: root.launch(menu.app, true)
                }

                MenuSep {}

                MenuRow {
                    label: DrawerState.isPinned(menu.app?.id ?? "") ? "Sık Kullanılanlardan Kaldır" : "Sık Kullanılanlara Ekle"
                    onClicked: {
                        DrawerState.togglePin(menu.app.id);
                        root.menuApp = null;
                    }
                }

                MenuSep {
                    visible: menu.actions.length > 0
                }

                Repeater {
                    model: menu.actions

                    delegate: MenuRow {
                        required property var modelData

                        label: modelData.name
                        onClicked: {
                            modelData.execute();
                            DrawerState.launched(menu.app.id);
                            Panels.drawerOpen = false;
                        }
                    }
                }
            }
        }
    }

    component SideHeader: BarText {
        Layout.leftMargin: 8
        Layout.bottomMargin: 3
        font.pixelSize: root.fs - 4
        weight: 650
        color: Qt.alpha(Theme.dim, 0.85)
    }

    component SideRow: Rectangle {
        id: srow

        property string icon
        property string glyph
        required property string label
        property string trail
        property bool on: false
        property bool dot: false
        signal clicked(var e)

        Layout.fillWidth: true
        implicitHeight: 28
        radius: 6
        color: srow.on ? Theme.selRaised : srowMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }

        IconImage {
            id: srowIcon
            visible: srow.icon !== ""
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 16
            source: srow.icon
        }

        BarText {
            id: srowGlyph
            visible: srow.icon === ""
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            horizontalAlignment: Text.AlignHCenter
            text: srow.glyph
            font.pixelSize: root.fs - 1
            color: srow.on ? root.accent : Qt.alpha(root.accent, 0.75)
        }

        BarText {
            anchors.left: parent.left
            anchors.leftMargin: 32
            anchors.right: srowTrail.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: srow.label
            elide: Text.ElideRight
            font.pixelSize: root.fs - 2
            weight: srow.on ? 600 : 500
            color: srow.on ? Theme.bright : Theme.text
        }

        Rectangle {
            visible: srow.dot
            anchors.right: srowTrail.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 5
            height: 5
            radius: 2.5
            color: Theme.green
        }

        BarText {
            id: srowTrail
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: srow.trail
            font.pixelSize: root.fs - 4
            weight: 500
            color: Qt.alpha(Theme.dim, srowMa.containsMouse || srow.on ? 1 : 0.6)
        }

        MouseArea {
            id: srowMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: e => srow.clicked(e)
        }
    }

    component ColHead: Item {
        id: ch

        property string text
        property bool sorted: false

        height: 28

        BarText {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: ch.text + (ch.sorted ? "  ⌃" : "")
            font.pixelSize: root.fs - 4
            weight: 600
            color: Theme.dim
        }

        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 14
            visible: ch.x > 0
            color: Theme.edge
        }
    }

    component MenuSep: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 10
        Layout.rightMargin: 10
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        implicitHeight: 1
        color: Qt.alpha(Theme.bright, 0.1)
    }

    component MenuRow: Rectangle {
        id: mrow

        required property string label
        property string keys
        signal clicked

        Layout.fillWidth: true
        implicitHeight: 24
        radius: 5
        color: mrowMa.containsMouse ? root.accent : "transparent"

        BarText {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: mrowKeys.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: mrow.label
            elide: Text.ElideRight
            font.pixelSize: root.fs - 2
            weight: 500
            color: mrowMa.containsMouse ? root.onAccent : Theme.text
        }

        BarText {
            id: mrowKeys
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: mrow.keys
            font.pixelSize: root.fs - 3
            weight: 500
            color: mrowMa.containsMouse ? Qt.alpha(root.onAccent, 0.75) : Theme.dim
        }

        MouseArea {
            id: mrowMa
            anchors.fill: parent
            hoverEnabled: true
            onClicked: mrow.clicked()
        }
    }

    component IconCell: Item {
        id: cell

        property var app
        property int cellIndex
        property bool current: false
        readonly property string icon: root.iconOf(cell.app)
        readonly property bool running: root.isRunning(cell.app)

        Item {
            id: iconBox

            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: 10
            }
            width: 54
            height: 54
            scale: area.pressed ? 0.92 : cell.current ? 1.07 : 1

            Behavior on scale {
                NumberAnimation {
                    duration: 170
                    easing.type: Easing.OutCubic
                }
            }

            IconImage {
                anchors.fill: parent
                visible: cell.icon !== ""
                source: cell.icon
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                visible: cell.icon === ""
                radius: 12
                color: Theme.rule
                border.width: 1
                border.color: Theme.edge

                BarText {
                    anchors.centerIn: parent
                    text: (cell.app?.name ?? "?").charAt(0).toUpperCase()
                    font.pixelSize: 20
                    weight: 650
                }
            }
        }

        Rectangle {
            id: pill
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: iconBox.bottom
            anchors.topMargin: 9
            width: Math.min(nameText.implicitWidth + 12, parent.width - 10)
            height: 19
            radius: 5
            color: cell.current ? root.accent : Qt.alpha(root.accent, 0)

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }

            BarText {
                id: nameText
                anchors.centerIn: parent
                width: Math.min(implicitWidth, pill.width - 12)
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.StyledText
                text: root.marked(cell.app?.name ?? "", cell.current)
                elide: Text.ElideRight
                font.pixelSize: root.fs - 2
                weight: cell.current ? 600 : 500
                color: cell.current ? root.onAccent : Theme.text

                Behavior on color {
                    ColorAnimation {
                        duration: 150
                    }
                }
            }
        }

        Rectangle {
            visible: cell.running
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: pill.bottom
            anchors.topMargin: 4
            width: 4
            height: 4
            radius: 2
            color: Theme.green
        }

        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            onPositionChanged: grid.currentIndex = cell.cellIndex
            onPressed: grid.currentIndex = cell.cellIndex
            onClicked: e => {
                if (e.button === Qt.RightButton)
                    root.openMenu(cell.app, mapToItem(null, e.x, e.y));
                else
                    root.launch(cell.app, e.button === Qt.MiddleButton);
            }
        }
    }

    component ListRow: Rectangle {
        id: row

        property var app
        property int rowIndex
        property bool current: false
        readonly property bool running: root.isRunning(row.app)

        implicitHeight: 28
        radius: 6
        color: row.rowIndex % 2 ? Qt.alpha(Theme.bright, 0.025) : "transparent"

        Row {
            anchors.fill: parent
            anchors.leftMargin: 6

            Item {
                width: (list.width - 6) * 0.5 + 6
                height: parent.height

                IconImage {
                    id: rowIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 18
                    source: root.iconOf(row.app)
                }

                BarText {
                    anchors.left: rowIcon.right
                    anchors.leftMargin: 9
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.StyledText
                    text: root.marked(row.app?.name ?? "", row.current)
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 2
                    weight: 500
                    color: row.current ? root.onAccent : Theme.text

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }
                }
            }

            BarText {
                width: (list.width - 6) * 0.3
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 8
                text: root.kindName(row.app)
                elide: Text.ElideRight
                font.pixelSize: root.fs - 3
                weight: 480
                color: row.current ? Qt.alpha(root.onAccent, 0.8) : Theme.dim
            }

            Row {
                width: (list.width - 6) * 0.2
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 8
                spacing: 6

                Rectangle {
                    visible: row.running
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: row.current ? root.onAccent : Theme.green
                }

                BarText {
                    text: row.running ? "Açık" : "—"
                    font.pixelSize: root.fs - 3
                    weight: 480
                    color: row.current ? Qt.alpha(root.onAccent, 0.8) : Theme.dim
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            onPositionChanged: list.currentIndex = row.rowIndex
            onPressed: list.currentIndex = row.rowIndex
            onClicked: e => {
                if (e.button === Qt.RightButton)
                    root.openMenu(row.app, mapToItem(null, e.x, e.y));
                else
                    root.launch(row.app, e.button === Qt.MiddleButton);
            }
        }
    }
}
