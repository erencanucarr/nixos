import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property var c: WeatherData.current
    readonly property var tr: Qt.locale("tr_TR")
    readonly property int inner: 860 - 2 * 18
    readonly property color rain: Qt.tint(Theme.dim, Qt.alpha(Theme.blue, 0.55))
    readonly property color sun: Qt.tint(Theme.bright, Qt.alpha("#f3dfa6", 0.35))

    readonly property var week: WeatherData.ready ? [WeatherData.today].concat(WeatherData.days) : []
    readonly property real weekMin: Math.min(...root.week.map(d => d.min ?? 0))
    readonly property real weekMax: Math.max(...root.week.map(d => d.max ?? 0))

    readonly property real dayFrac: (clock.date - WeatherData.sunriseAt) / Math.max(1, WeatherData.sunsetAt - WeatherData.sunriseAt)
    readonly property bool daylight: root.dayFrac >= 0 && root.dayFrac <= 1

    property real intro: 0

    function deg(v: var): string {
        if (v === null || v === undefined)
            return "–";
        return `${String(Math.round(v)).replace("-", "−")}°`;
    }

    function upper(s: string): string {
        return s.toLocaleUpperCase("tr-TR");
    }

    function span(ms: real): string {
        const m = Math.max(0, Math.round(ms / 60000));
        const h = Math.floor(m / 60);
        return h > 0 ? `${h} sa ${m % 60} dk` : `${m} dk`;
    }

    function compass(d: var): string {
        if (d === null || d === undefined)
            return "";
        return ["K", "KD", "D", "GD", "G", "GB", "B", "KB"][Math.round(d / 45) % 8];
    }

    function reveal(i: int): real {
        const x = Math.max(0, Math.min(1, (root.intro * 620 - i * 45) / 360));
        return x >= 1 ? 1 : 1 - Math.pow(2, -10 * x);
    }

    contentWidth: WeatherData.ready ? 860 : 344
    contentHeight: (WeatherData.ready ? body.implicitHeight : waiting.implicitHeight) + 36

    Behavior on contentHeight {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutQuint
        }
    }

    NumberAnimation on intro {
        id: introAnim
        from: 0
        to: 1
        duration: 620
        running: false
    }

    onVisibleChanged: if (visible)
        introAnim.restart()
    Component.onCompleted: introAnim.restart()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    ColumnLayout {
        id: waiting

        visible: !WeatherData.ready
        x: 18
        y: 18
        width: root.contentWidth - 36
        spacing: 6

        BarText {
            text: root.upper(WeatherData.place)
            font.pixelSize: 10
            font.letterSpacing: 0.8
            weight: 600
            color: Theme.dim
        }

        BarText {
            Layout.topMargin: 2
            text: WeatherData.failed ? "Hava durumu alınamadı" : "Hava durumu yükleniyor…"
            font.pixelSize: root.fs + 1
            font.letterSpacing: -0.2
            weight: 600
            color: WeatherData.failed ? Theme.hot : Theme.bright
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            BarText {
                Layout.fillWidth: true
                text: WeatherData.failed ? "Open-Meteo'ya bağlanılamadı." : "Open-Meteo'dan veri bekleniyor."
                font.pixelSize: root.fs - 3
                weight: 450
                color: Theme.dim
            }

            Refresh {}
        }
    }

    RowLayout {
        id: body

        visible: WeatherData.ready
        x: 18
        y: 18
        width: root.inner
        spacing: 0

        ColumnLayout {
            Layout.preferredWidth: 232
            Layout.maximumWidth: 232
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            spacing: 0

            Heading {
                text: WeatherData.place
                side: WeatherData.glyph
                sideSize: 16
                sideColor: Theme.bright
                opacity: root.reveal(0)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                opacity: root.reveal(0)
                transform: Translate {
                    y: (1 - root.reveal(0)) * 6
                }

                BarText {
                    Layout.alignment: Qt.AlignVCenter
                    text: root.deg(root.c.temp)
                    font.pixelSize: 52
                    font.letterSpacing: -2.4
                    weight: 280
                    color: Theme.bright
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    spacing: 3

                    BarText {
                        Layout.fillWidth: true
                        text: WeatherData.condition
                        elide: Text.ElideRight
                        font.pixelSize: root.fs + 1
                        font.letterSpacing: -0.2
                        weight: 600
                        color: Theme.bright
                    }

                    BarText {
                        text: `Hissedilen ${root.deg(root.c.feels)}`
                        font.pixelSize: root.fs - 2
                        weight: 450
                        color: Theme.dim
                    }

                    Row {
                        spacing: 8

                        BarText {
                            text: `Y ${root.deg(WeatherData.today.max)}`
                            font.pixelSize: root.fs - 3
                            weight: 550
                            color: Theme.text
                        }

                        BarText {
                            text: `D ${root.deg(WeatherData.today.min)}`
                            font.pixelSize: root.fs - 3
                            weight: 550
                            color: Theme.dim
                        }
                    }
                }
            }

            Tile {
                Layout.fillWidth: true
                Layout.topMargin: 14
                implicitHeight: statCol.implicitHeight + 8
                opacity: root.reveal(1)
                transform: Translate {
                    y: (1 - root.reveal(1)) * 6
                }

                ColumnLayout {
                    id: statCol

                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 4
                    }
                    spacing: 0

                    Metric {
                        label: "Nem"
                        value: `%${root.c.humidity ?? "–"}`
                        level: (root.c.humidity ?? 0) / 100
                    }

                    Metric {
                        label: "Rüzgâr"
                        value: `${root.c.wind ?? "–"}`
                        unit: "km/sa"
                        note: root.compass(root.c.windDir)
                        heading: root.c.windDir ?? -1
                    }

                    Metric {
                        label: "Yağış"
                        value: `%${root.c.rain ?? "–"}`
                        level: (root.c.rain ?? 0) / 100
                        tone: (root.c.rain ?? 0) >= 40 ? root.rain : Theme.bright
                        last: true
                    }
                }
            }

            Item {
                Layout.fillHeight: true
                implicitHeight: 12
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 0
                Layout.leftMargin: 2
                spacing: 8
                opacity: root.reveal(5)

                BarText {
                    Layout.fillWidth: true
                    text: WeatherData.failed ? `Bağlanamadı · veri ${Qt.formatDateTime(WeatherData.updated, "HH:mm")}` : `Son güncelleme ${Qt.formatDateTime(WeatherData.updated, "HH:mm")}`
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: WeatherData.failed ? Theme.hot : Theme.dim
                }

                Refresh {}
            }
        }

        Divider {}

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            spacing: 0

            Heading {
                text: "24 saat"
                side: chart.peak ? `en yüksek ${root.deg(chart.peak.temp)} · ${Qt.formatDateTime(chart.peak.time, "HH:mm")}` : ""
                opacity: root.reveal(3)
            }

            Tile {
                id: chartTile

                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: 118
                visible: chart.hours.length > 1
                opacity: root.reveal(3)
                transform: Translate {
                    y: (1 - root.reveal(3)) * 6
                }

                Item {
                    id: chart

                    readonly property var hours: WeatherData.hours
                    readonly property var temps: hours.map(h => h.temp)
                    readonly property real lo: Math.min(...temps)
                    readonly property real hi: Math.max(...temps)
                    readonly property var peak: hours.length ? hours.reduce((a, b) => b.temp > a.temp ? b : a) : null
                    readonly property real nowX: Math.max(0, Math.min(1, (clock.date - (hours[0]?.time ?? clock.date)) / 3600000 / Math.max(1, hours.length - 1)))
                    readonly property real plotTop: 26
                    readonly property real plotBottom: height - 42
                    readonly property real floor: height - 24
                    property int hover: -1

                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    function xAt(i: real): real {
                        return i / Math.max(1, hours.length - 1) * width;
                    }

                    function yAt(t: real): real {
                        const r = Math.max(1, hi - lo);
                        return plotBottom - (t - lo) / r * (plotBottom - plotTop);
                    }

                    Canvas {
                        id: curve

                        readonly property real shown: root.reveal(3)

                        anchors.fill: parent
                        onShownChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()

                        Connections {
                            target: WeatherData
                            function onHoursChanged(): void {
                                curve.requestPaint();
                            }
                        }

                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            const hs = chart.hours;
                            const n = hs.length;
                            if (n < 2)
                                return;
                            const step = width / (n - 1);
                            for (let i = 0; i < n; i++) {
                                if (hs[i].night && (i === 0 || !hs[i - 1].night)) {
                                    let j = i;
                                    while (j + 1 < n && hs[j + 1].night)
                                        j++;
                                    const x0 = Math.max(0, Math.round((i - 0.5) * step));
                                    const x1 = Math.min(width, Math.round((j + 0.5) * step));
                                    ctx.fillStyle = Qt.alpha(Theme.bright, 0.025);
                                    ctx.fillRect(x0, 8, x1 - x0, chart.floor - 8);
                                }
                                const r = hs[i].rain ?? 0;
                                if (r > 0) {
                                    const bh = Math.max(1, r / 100 * 14);
                                    ctx.fillStyle = Qt.alpha(root.rain, 0.22 + r / 100 * 0.4);
                                    ctx.fillRect(Math.round(i * step - 1.5), chart.floor - bh, 3, bh);
                                }
                            }
                            ctx.fillStyle = Qt.alpha(Theme.edge, 0.9);
                            ctx.fillRect(0, chart.floor, width, 1);
                            const pts = hs.map((h, i) => ({
                                        x: i * step,
                                        y: chart.yAt(h.temp)
                                    }));
                            const path = () => {
                                ctx.moveTo(pts[0].x, pts[0].y);
                                for (let i = 1; i < n; i++) {
                                    const p0 = pts[Math.max(0, i - 2)];
                                    const p1 = pts[i - 1];
                                    const p2 = pts[i];
                                    const p3 = pts[Math.min(n - 1, i + 1)];
                                    ctx.bezierCurveTo(p1.x + (p2.x - p0.x) / 6, p1.y + (p2.y - p0.y) / 6, p2.x - (p3.x - p1.x) / 6, p2.y - (p3.y - p1.y) / 6, p2.x, p2.y);
                                }
                            };
                            ctx.save();
                            ctx.beginPath();
                            ctx.rect(0, 0, width * curve.shown, height);
                            ctx.clip();
                            ctx.beginPath();
                            path();
                            ctx.lineTo(width, chart.floor);
                            ctx.lineTo(0, chart.floor);
                            ctx.closePath();
                            const g = ctx.createLinearGradient(0, chart.plotTop, 0, chart.floor);
                            g.addColorStop(0, Qt.alpha(Theme.bright, 0.13));
                            g.addColorStop(1, Qt.alpha(Theme.bright, 0));
                            ctx.fillStyle = g;
                            ctx.fill();
                            ctx.beginPath();
                            path();
                            ctx.strokeStyle = Qt.alpha(Theme.bright, 0.85);
                            ctx.lineWidth = 1.5;
                            ctx.lineJoin = "round";
                            ctx.stroke();
                            ctx.restore();
                        }
                    }

                    Repeater {
                        model: chart.hours.length > 1 ? [0, 6, 12, 18, 24].filter(i => i < chart.hours.length) : []

                        delegate: BarText {
                            required property int modelData

                            x: Math.max(0, Math.min(chart.width - width, chart.xAt(modelData) - width / 2))
                            y: chart.height - height - 5
                            text: modelData === 0 ? "Şimdi" : Qt.formatDateTime(chart.hours[modelData].time, "HH")
                            font.pixelSize: 10
                            font.letterSpacing: 0.3
                            weight: modelData === 0 ? 600 : 500
                            color: Theme.dim
                            opacity: modelData === 0 ? 1 : 0.7
                        }
                    }

                    Rectangle {
                        readonly property int i: chart.hover >= 0 ? chart.hover : 0
                        readonly property real cx: chart.hover >= 0 ? chart.xAt(i) : chart.nowX * chart.width

                        x: cx - 0.5
                        y: chart.plotTop - 6
                        width: 1
                        height: chart.floor - y
                        color: Qt.alpha(Theme.bright, chart.hover >= 0 ? 0.25 : 0.12)

                        Behavior on x {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutQuint
                            }
                        }
                    }

                    Rectangle {
                        id: dot

                        readonly property int i: Math.max(0, chart.hover)
                        readonly property real t: chart.hover >= 0 ? chart.hours[i]?.temp ?? 0 : root.c.temp ?? chart.hours[0]?.temp ?? 0

                        visible: chart.hours.length > 1
                        x: (chart.hover >= 0 ? chart.xAt(i) : chart.nowX * chart.width) - width / 2
                        y: chart.yAt(Math.max(chart.lo, Math.min(chart.hi, t))) - height / 2
                        width: 9
                        height: 9
                        radius: 4.5
                        color: Theme.bright
                        border.width: 2
                        border.color: Theme.raised
                        opacity: curve.shown

                        Behavior on x {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutQuint
                            }
                        }
                        Behavior on y {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutQuint
                            }
                        }
                    }

                    BarText {
                        readonly property var h: chart.hours[Math.max(0, chart.hover)]

                        x: Math.max(0, Math.min(chart.width - width, dot.x + dot.width / 2 - width / 2))
                        y: 4
                        text: chart.hover >= 0 && h ? `${Qt.formatDateTime(h.time, "HH:mm")}  ${root.deg(h.temp)}${(h.rain ?? 0) > 0 ? `  %${h.rain}` : ""}` : `${root.deg(root.c.temp)}`
                        font.pixelSize: 10
                        font.letterSpacing: 0.3
                        weight: 600
                        color: Theme.bright
                        opacity: curve.shown
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: e => chart.hover = Math.round(e.x / chart.width * (chart.hours.length - 1))
                        onExited: chart.hover = -1
                    }
                }
            }

            Tile {
                Layout.fillWidth: true
                Layout.topMargin: 8
                implicitHeight: 92
                opacity: root.reveal(2)
                transform: Translate {
                    y: (1 - root.reveal(2)) * 6
                }

                Canvas {
                    id: arc

                    readonly property real p: Math.max(0, Math.min(1, root.dayFrac))
                    readonly property real shown: root.reveal(2)

                    anchors.fill: parent
                    anchors.topMargin: 12
                    anchors.bottomMargin: 30
                    anchors.leftMargin: 64
                    anchors.rightMargin: 64

                    onPChanged: requestPaint()
                    onShownChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const w = width;
                        const h = height;
                        const base = h - 1;
                        const pt = t => ({
                                    x: t * w,
                                    y: base - Math.sin(Math.PI * t) * (h - 6)
                                });
                        ctx.strokeStyle = Qt.alpha(Theme.dim, 0.35);
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.moveTo(-40, base + 0.5);
                        ctx.lineTo(w + 40, base + 0.5);
                        ctx.stroke();
                        ctx.setLineDash([2, 3]);
                        ctx.strokeStyle = Qt.alpha(Theme.dim, 0.45);
                        ctx.beginPath();
                        for (let i = 0; i <= 48; i++) {
                            const q = pt(i / 48);
                            i === 0 ? ctx.moveTo(q.x, q.y) : ctx.lineTo(q.x, q.y);
                        }
                        ctx.stroke();
                        ctx.setLineDash([]);
                        if (!root.daylight)
                            return;
                        const end = arc.p * arc.shown;
                        const steps = Math.max(2, Math.ceil(end * 48));
                        ctx.beginPath();
                        ctx.moveTo(0, base);
                        for (let i = 0; i <= steps; i++) {
                            const q = pt(end * i / steps);
                            ctx.lineTo(q.x, q.y);
                        }
                        ctx.lineTo(pt(end).x, base);
                        ctx.closePath();
                        const g = ctx.createLinearGradient(0, 0, 0, h);
                        g.addColorStop(0, Qt.alpha(root.sun, 0.16));
                        g.addColorStop(1, Qt.alpha(root.sun, 0));
                        ctx.fillStyle = g;
                        ctx.fill();
                        ctx.beginPath();
                        for (let i = 0; i <= steps; i++) {
                            const q = pt(end * i / steps);
                            i === 0 ? ctx.moveTo(q.x, q.y) : ctx.lineTo(q.x, q.y);
                        }
                        ctx.strokeStyle = Qt.alpha(root.sun, 0.9);
                        ctx.lineWidth = 1.5;
                        ctx.stroke();
                        const s = pt(end);
                        ctx.fillStyle = Qt.alpha(root.sun, 0.18);
                        ctx.beginPath();
                        ctx.arc(s.x, s.y, 7, 0, 2 * Math.PI);
                        ctx.fill();
                        ctx.fillStyle = root.sun;
                        ctx.beginPath();
                        ctx.arc(s.x, s.y, 3.5, 0, 2 * Math.PI);
                        ctx.fill();
                    }
                }

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 12
                    anchors.bottomMargin: 10
                    spacing: 2

                    Label {
                        text: "DOĞUŞ"
                    }

                    BarText {
                        text: WeatherData.sunrise
                        font.pixelSize: root.fs - 1
                        weight: 550
                        color: Theme.text
                    }
                }

                ColumnLayout {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 12
                    anchors.bottomMargin: 10
                    spacing: 2

                    Label {
                        Layout.alignment: Qt.AlignRight
                        text: "BATIŞ"
                    }

                    BarText {
                        Layout.alignment: Qt.AlignRight
                        text: WeatherData.sunset
                        font.pixelSize: root.fs - 1
                        weight: 550
                        color: Theme.text
                    }
                }

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 11
                    text: root.daylight ? `Gün batımına ${root.span(WeatherData.sunsetAt - clock.date)}` : root.dayFrac < 0 ? `Gün doğumuna ${root.span(WeatherData.sunriseAt - clock.date)}` : `${root.span(WeatherData.sunsetAt - WeatherData.sunriseAt)} gün ışığı`
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }
            }
        }

        Divider {}

        ColumnLayout {
            Layout.preferredWidth: 258
            Layout.maximumWidth: 258
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            spacing: 0

            Heading {
                text: `${root.week.length} günlük tahmin`
                side: `${root.deg(root.weekMin)} – ${root.deg(root.weekMax)}`
                opacity: root.reveal(4)
            }

            Tile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: weekCol.implicitHeight + 8
                opacity: root.reveal(4)
                transform: Translate {
                    y: (1 - root.reveal(4)) * 6
                }

                ColumnLayout {
                    id: weekCol

                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        bottom: parent.bottom
                        margins: 4
                    }
                    spacing: 0

                    Repeater {
                        model: root.week

                        delegate: Rectangle {
                            id: day

                            required property var modelData
                            required property int index
                            readonly property bool first: index === 0
                            readonly property real r: Math.max(1, root.weekMax - root.weekMin)

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            implicitHeight: 34
                            radius: 8
                            color: dayMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 150
                                }
                            }

                            MouseArea {
                                id: dayMa
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            Rectangle {
                                visible: day.index < root.week.length - 1
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                height: 1
                                color: Qt.alpha(Theme.edge, 0.8)
                            }

                            BarText {
                                id: dayName
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 42
                                text: day.first ? "Bugün" : root.tr.toString(day.modelData.date, "ddd")
                                font.pixelSize: root.fs - 2
                                weight: day.first ? 620 : 520
                                color: day.first ? Theme.bright : Theme.text
                            }

                            BarText {
                                id: dayIcon
                                anchors.left: dayName.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: 24
                                horizontalAlignment: Text.AlignHCenter
                                text: WeatherData.glyphFor(day.modelData.code, false)
                                font.pixelSize: 16
                                color: Theme.text
                            }

                            BarText {
                                id: dayRain
                                anchors.left: dayIcon.right
                                anchors.leftMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                width: 32
                                text: (day.modelData.rain ?? 0) >= 10 ? `%${day.modelData.rain}` : ""
                                font.pixelSize: 10
                                weight: 600
                                color: (day.modelData.rain ?? 0) >= 40 ? root.rain : Theme.dim
                            }

                            BarText {
                                id: dayMin
                                anchors.left: dayRain.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                horizontalAlignment: Text.AlignRight
                                text: root.deg(day.modelData.min)
                                font.pixelSize: root.fs - 2
                                weight: 500
                                color: Theme.dim
                            }

                            BarText {
                                id: dayMax
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                horizontalAlignment: Text.AlignRight
                                text: root.deg(day.modelData.max)
                                font.pixelSize: root.fs - 2
                                weight: 600
                                color: Theme.bright
                            }

                            Rectangle {
                                id: track

                                anchors.left: dayMin.right
                                anchors.right: dayMax.left
                                anchors.leftMargin: 10
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                height: 4
                                radius: 2
                                color: Qt.alpha(Theme.bright, 0.07)

                                Rectangle {
                                    readonly property real a: ((day.modelData.min ?? 0) - root.weekMin) / day.r
                                    readonly property real b: ((day.modelData.max ?? 0) - root.weekMin) / day.r
                                    readonly property real grow: root.reveal(4 + day.index * 0.4)

                                    x: a * track.width
                                    width: Math.max(track.height, (b - a) * track.width * grow)
                                    height: parent.height
                                    radius: parent.radius
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop {
                                            position: 0
                                            color: Qt.alpha(Theme.bright, 0.35)
                                        }
                                        GradientStop {
                                            position: 1
                                            color: Qt.alpha(Theme.bright, 0.85)
                                        }
                                    }

                                    Behavior on x {
                                        NumberAnimation {
                                            duration: 240
                                            easing.type: Easing.OutQuint
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: day.first && root.c.temp !== undefined && root.c.temp !== null
                                    x: Math.max(0, Math.min(1, ((root.c.temp ?? 0) - root.weekMin) / day.r)) * track.width - width / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: Theme.bright
                                    border.width: 2
                                    border.color: Theme.raised
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component Divider: Rectangle {
        Layout.fillHeight: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        implicitWidth: 1
        color: Theme.edge
        opacity: root.reveal(1)
    }

    component Label: BarText {
        font.pixelSize: 10
        font.letterSpacing: 0.8
        weight: 600
        color: Theme.dim
    }

    component Tile: Rectangle {
        radius: 12
        color: Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: Theme.edge
    }

    component Heading: RowLayout {
        id: heading

        property string text
        property string side
        property int sideSize: root.fs - 4
        property color sideColor: Theme.dim

        Layout.fillWidth: true
        Layout.bottomMargin: 8
        Layout.leftMargin: 2
        Layout.rightMargin: 2
        spacing: 8

        BarText {
            Layout.fillWidth: true
            text: root.upper(heading.text)
            font.pixelSize: 10
            font.letterSpacing: 0.8
            weight: 650
            color: Theme.dim
        }

        BarText {
            text: heading.side
            font.pixelSize: heading.sideSize
            weight: 500
            color: heading.sideColor
            opacity: 0.75
        }
    }

    component Metric: Item {
        id: metric

        required property string label
        required property string value
        property string unit
        property string note
        property real level: -1
        property real heading: -1
        property color tone: Theme.bright
        property bool last: false

        Layout.fillWidth: true
        implicitHeight: 32

        Rectangle {
            visible: !metric.last
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: 1
            color: Qt.alpha(Theme.edge, 0.8)
        }

        BarText {
            id: metricLabel
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 62
            text: root.upper(metric.label)
            font.pixelSize: 10
            font.letterSpacing: 0.8
            weight: 600
            color: Theme.dim
        }

        RowLayout {
            id: metricValue
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            BarText {
                Layout.alignment: Qt.AlignBaseline
                text: metric.value
                font.pixelSize: root.fs
                font.letterSpacing: -0.2
                weight: 550
                color: Theme.bright
            }

            BarText {
                Layout.alignment: Qt.AlignBaseline
                visible: metric.unit !== ""
                text: metric.unit
                font.pixelSize: 10
                weight: 550
                color: Theme.dim
            }
        }

        Rectangle {
            visible: metric.level >= 0
            anchors.left: metricLabel.right
            anchors.right: metricValue.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 3
            radius: 1.5
            color: Qt.alpha(Theme.bright, 0.07)

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, metric.level)) * root.reveal(2)
                height: parent.height
                radius: parent.radius
                color: Qt.alpha(metric.tone, 0.7)
            }
        }

        Row {
            visible: metric.heading >= 0
            anchors.left: metricLabel.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: "↑"
                rotation: metric.heading + 180
                font.pixelSize: 12
                weight: 600
                color: Theme.text
            }

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: metric.note
                font.pixelSize: 10
                font.letterSpacing: 0.6
                weight: 650
                color: Theme.dim
            }
        }
    }

    component Refresh: Rectangle {
        id: btn

        implicitWidth: refreshRow.implicitWidth + 16
        implicitHeight: 24
        radius: 8
        color: refreshMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.ground, 0.45)
        border.width: 1
        border.color: Theme.edge
        scale: refreshMa.pressed ? 0.97 : 1

        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutQuint
            }
        }

        Row {
            id: refreshRow
            anchors.centerIn: parent
            spacing: 5

            BarText {
                id: spin
                anchors.verticalCenter: parent.verticalCenter
                text: String.fromCodePoint(0xF0450)
                font.pixelSize: 12
                color: refreshMa.containsMouse ? Theme.bright : Theme.dim

                RotationAnimation on rotation {
                    running: WeatherData.loading
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 800
                    onRunningChanged: if (!running)
                        spin.rotation = 0
                }
            }

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherData.loading ? "Yenileniyor" : "Yenile"
                font.pixelSize: root.fs - 4
                weight: 600
                color: refreshMa.containsMouse ? Theme.bright : Theme.text
            }
        }

        MouseArea {
            id: refreshMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: WeatherData.refresh()
        }
    }
}
