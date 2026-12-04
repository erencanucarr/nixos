import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property color accent: Theme.bright
    readonly property var tr: Qt.locale("tr_TR")
    readonly property int inner: 344 - 2 * 18

    property date month: firstOf(clock.date)
    property var picked: null
    property bool adding: false
    readonly property date focusDay: picked ?? clock.date
    readonly property var focusNotes: Notes.list(root.focusDay)
    readonly property bool onToday: root.sameDay(root.month, root.firstOf(clock.date)) && (!root.picked || root.sameDay(root.picked, clock.date))

    readonly property var holidays: ({
            "01-01": "Yılbaşı",
            "04-23": "Ulusal Egemenlik ve Çocuk Bayramı",
            "05-01": "Emek ve Dayanışma Günü",
            "05-19": "Atatürk'ü Anma, Gençlik ve Spor Bayramı",
            "07-15": "Demokrasi ve Millî Birlik Günü",
            "08-30": "Zafer Bayramı",
            "10-29": "Cumhuriyet Bayramı"
        })

    readonly property var days: {
        const first = root.month;
        const start = new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7);
        return Array.from({
            length: 42
        }, (_, i) => new Date(start.getFullYear(), start.getMonth(), start.getDate() + i));
    }

    function firstOf(d: date): date {
        return new Date(d.getFullYear(), d.getMonth(), 1);
    }

    function setMonth(d: date): void {
        const next = root.firstOf(d);
        const dir = Math.sign(next - root.month);
        if (dir === 0)
            return;
        grid.jumping = true;
        root.month = next;
        grid.jumping = false;
        slide.from = dir * 28;
        slideAnim.restart();
    }

    function shift(months: int): void {
        root.setMonth(new Date(root.month.getFullYear(), root.month.getMonth() + months, 1));
    }

    function sameDay(a: var, b: var): bool {
        return !!a && !!b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function holiday(d: date): string {
        const key = `${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
        return root.holidays[key] ?? "";
    }

    function isoWeek(d: date): int {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7);
        const jan4 = new Date(t.getFullYear(), 0, 4);
        return 1 + Math.round(((t - jan4) / 86400000 - 3 + (jan4.getDay() + 6) % 7) / 7);
    }

    function dayOfYear(d: date): int {
        return Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(d.getFullYear(), 0, 1)) / 86400000) + 1;
    }

    function distance(d: date): string {
        const today = new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate());
        const n = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - today) / 86400000);
        if (n === 0)
            return "bugün";
        if (n === 1)
            return "yarın";
        if (n === -1)
            return "dün";
        const a = Math.abs(n);
        return `${a} gün ${n > 0 ? "sonra" : "önce"}`;
    }

    function upper(s: string): string {
        return s.toLocaleUpperCase("tr-TR");
    }

    contentWidth: 344
    contentHeight: body.implicitHeight + 36

    Behavior on contentHeight {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutQuint
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    ColumnLayout {
        id: body

        x: 18
        y: 18
        width: root.inner
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            BarText {
                Layout.alignment: Qt.AlignVCenter
                text: clock.date.getDate()
                font.pixelSize: 46
                font.letterSpacing: -2
                weight: 300
                color: Theme.bright
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: true
                spacing: 2

                BarText {
                    text: root.tr.toString(clock.date, "dddd")
                    font.pixelSize: root.fs + 1
                    font.letterSpacing: -0.2
                    weight: 600
                    color: Theme.bright
                }

                BarText {
                    text: root.tr.toString(clock.date, "MMMM yyyy")
                    font.pixelSize: root.fs - 2
                    weight: 450
                    color: Theme.dim
                }
            }

            Item {
                Layout.fillWidth: true
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                BarText {
                    Layout.alignment: Qt.AlignRight
                    text: `${root.isoWeek(clock.date)}. HAFTA`
                    font.pixelSize: 10
                    font.letterSpacing: 0.8
                    weight: 600
                    color: Theme.dim
                }

                BarText {
                    Layout.alignment: Qt.AlignRight
                    text: `${root.dayOfYear(clock.date)}. GÜN`
                    font.pixelSize: 10
                    font.letterSpacing: 0.8
                    weight: 600
                    color: Theme.dim
                    opacity: 0.6
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 14
            Layout.bottomMargin: 14
            implicitHeight: 1
            color: Theme.edge
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 2
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                BarText {
                    Layout.alignment: Qt.AlignBaseline
                    text: root.tr.toString(root.month, "MMMM")
                    font.pixelSize: root.fs
                    font.letterSpacing: -0.2
                    weight: 620
                    color: Theme.bright
                }

                BarText {
                    Layout.alignment: Qt.AlignBaseline
                    Layout.fillWidth: true
                    text: root.month.getFullYear()
                    font.pixelSize: root.fs
                    weight: 400
                    color: Theme.dim
                }
            }

            Rectangle {
                implicitWidth: navRow.implicitWidth + 6
                implicitHeight: 28
                radius: 9
                color: Qt.alpha(Theme.ground, 0.45)
                border.width: 1
                border.color: Theme.edge

                Row {
                    id: navRow
                    anchors.centerIn: parent
                    spacing: 0

                    Step {
                        text: Glyph.chevronLeft
                        glyphSize: root.fs
                        onClicked: root.shift(-1)
                    }

                    Step {
                        width: implicitWidth + 16
                        text: "Bugün"
                        glyphSize: root.fs - 4
                        textWeight: 600
                        active: !root.onToday
                        onClicked: {
                            root.setMonth(clock.date);
                            root.picked = null;
                        }
                    }

                    Step {
                        text: Glyph.chevronRight
                        glyphSize: root.fs
                        onClicked: root.shift(1)
                    }
                }
            }
        }

        Item {
            id: grid

            property bool jumping: false
            readonly property real weekCol: 20
            readonly property real cell: (width - weekCol) / 7
            readonly property real rowH: 36
            readonly property real headH: 28
            readonly property int pickedIndex: root.picked ? root.days.findIndex(d => root.sameDay(d, root.picked)) : -1

            Layout.fillWidth: true
            Layout.topMargin: 8
            implicitHeight: headH + 6 * rowH
            clip: true

            Repeater {
                model: ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]

                delegate: BarText {
                    required property string modelData
                    required property int index

                    x: grid.weekCol + index * grid.cell
                    width: grid.cell
                    height: grid.headH
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: root.upper(modelData)
                    font.pixelSize: 10
                    font.letterSpacing: 0.8
                    weight: 600
                    color: Theme.dim
                    opacity: index >= 5 ? 0.5 : 0.8
                }
            }

            Item {
                id: slide

                property real from: 0

                y: grid.headH
                width: grid.width
                height: 6 * grid.rowH

                ParallelAnimation {
                    id: slideAnim

                    NumberAnimation {
                        target: slide
                        property: "x"
                        from: slide.from
                        to: 0
                        duration: 320
                        easing.type: Easing.OutQuint
                    }
                    NumberAnimation {
                        target: slide
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }

                Rectangle {
                    id: ring

                    readonly property int col: grid.pickedIndex % 7
                    readonly property int rowIx: Math.floor(grid.pickedIndex / 7)

                    visible: grid.pickedIndex >= 0
                    width: 32
                    height: 32
                    radius: 16
                    x: grid.weekCol + col * grid.cell + (grid.cell - width) / 2
                    y: rowIx * grid.rowH + (grid.rowH - height) / 2
                    color: Theme.selRaised
                    border.width: 1
                    border.color: Qt.alpha(root.accent, 0.7)

                    Behavior on x {
                        enabled: !grid.jumping
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutQuint
                        }
                    }
                    Behavior on y {
                        enabled: !grid.jumping
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutQuint
                        }
                    }
                }

                Repeater {
                    model: 6

                    delegate: BarText {
                        required property int index

                        x: 0
                        y: index * grid.rowH
                        width: grid.weekCol
                        height: grid.rowH
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        topPadding: 3
                        text: root.isoWeek(root.days[index * 7])
                        font.pixelSize: 10
                        weight: 500
                        color: Theme.dim
                        opacity: 0.4
                    }
                }

                Repeater {
                    model: root.days

                    delegate: Item {
                        id: day

                        required property var modelData
                        required property int index
                        readonly property bool inMonth: modelData.getMonth() === root.month.getMonth()
                        readonly property bool today: root.sameDay(modelData, clock.date)
                        readonly property bool isPicked: root.sameDay(modelData, root.picked)
                        readonly property string holiday: root.holiday(modelData)
                        readonly property bool noted: Notes.list(modelData).length > 0
                        readonly property bool weekend: index % 7 >= 5

                        x: grid.weekCol + (index % 7) * grid.cell
                        y: Math.floor(index / 7) * grid.rowH
                        width: grid.cell
                        height: grid.rowH
                        scale: dayMa.pressed ? 0.92 : 1

                        Behavior on scale {
                            NumberAnimation {
                                duration: 140
                                easing.type: Easing.OutQuint
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 32
                            height: 32
                            radius: 16
                            opacity: day.inMonth ? 1 : 0.4
                            color: day.today ? root.accent : dayMa.containsMouse && !day.isPicked ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 150
                                }
                            }
                        }

                        BarText {
                            anchors.centerIn: parent
                            text: day.modelData.getDate()
                            font.pixelSize: root.fs - 1
                            weight: day.today ? 650 : day.isPicked ? 600 : 450
                            color: day.today ? Theme.ground : !day.inMonth ? Qt.alpha(Theme.dim, 0.3) : day.isPicked ? Theme.bright : day.holiday ? root.accent : day.weekend ? Theme.dim : Theme.text
                        }

                        Row {
                            anchors {
                                horizontalCenter: parent.horizontalCenter
                                top: parent.verticalCenter
                                topMargin: 9
                            }
                            spacing: 2

                            Rectangle {
                                visible: day.holiday !== "" && day.inMonth
                                width: 3
                                height: 3
                                radius: 1.5
                                color: day.today ? Theme.ground : root.accent
                            }

                            Rectangle {
                                visible: day.noted
                                width: 3
                                height: 3
                                radius: 1.5
                                opacity: day.inMonth ? 1 : 0.4
                                color: day.today ? Theme.ground : Theme.bright
                            }
                        }

                        MouseArea {
                            id: dayMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: e => {
                                const right = e.button === Qt.RightButton;
                                root.picked = !right && root.sameDay(day.modelData, root.picked) ? null : day.modelData;
                                root.adding = right;
                                if (!day.inMonth)
                                    root.setMonth(day.modelData);
                            }
                        }
                    }
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: e => root.shift(e.angleDelta.y > 0 ? -1 : 1)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 14
            Layout.bottomMargin: 8
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            spacing: 8

            BarText {
                Layout.fillWidth: true
                text: root.upper(root.picked ? root.tr.toString(root.picked, "d MMMM, dddd") : "Bugün")
                elide: Text.ElideRight
                font.pixelSize: 10
                font.letterSpacing: 0.8
                weight: 650
                color: Theme.dim
            }

            BarText {
                text: root.picked ? root.distance(root.picked) : root.tr.toString(clock.date, "d MMMM")
                font.pixelSize: root.fs - 4
                weight: 500
                color: Theme.dim
                opacity: 0.75
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: notesCol.implicitHeight + 8
            radius: 12
            color: Qt.alpha(Theme.ground, 0.45)
            border.width: 1
            border.color: Theme.edge

            ColumnLayout {
                id: notesCol

                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 4
                }
                spacing: 0

                Item {
                    readonly property string what: root.holiday(root.focusDay)

                    visible: what !== ""
                    Layout.fillWidth: true
                    implicitHeight: 34

                    Rectangle {
                        id: holidayDot
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 6
                        height: 6
                        radius: 3
                        color: root.accent
                    }

                    BarText {
                        anchors.left: holidayDot.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.what
                        elide: Text.ElideRight
                        font.pixelSize: root.fs - 2
                        weight: 520
                        color: root.accent
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        height: 1
                        color: Qt.alpha(Theme.edge, 0.8)
                    }
                }

                Repeater {
                    model: root.focusNotes

                    delegate: Rectangle {
                        id: note

                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: Math.max(36, noteBody.implicitHeight + 20)
                        radius: 8
                        color: noteMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }

                        MouseArea {
                            id: noteMa
                            anchors.fill: parent
                            hoverEnabled: true
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            height: 1
                            color: Qt.alpha(Theme.edge, 0.8)
                        }

                        BarText {
                            id: noteTime
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.top: noteBody.top
                            width: 40
                            text: note.modelData.time || "—"
                            font.pixelSize: root.fs - 3
                            weight: 600
                            color: note.modelData.reminded ? Qt.alpha(Theme.dim, 0.7) : root.accent
                        }

                        BarText {
                            id: noteBody
                            anchors.left: noteTime.right
                            anchors.leftMargin: 8
                            anchors.right: parent.right
                            anchors.rightMargin: 34
                            anchors.top: parent.top
                            anchors.topMargin: 10
                            text: note.modelData.text
                            wrapMode: Text.Wrap
                            font.pixelSize: root.fs - 3
                            weight: 450
                            lineHeight: 1.15
                            color: note.modelData.reminded ? Theme.dim : Theme.text
                        }

                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.top: parent.top
                            anchors.topMargin: 7
                            width: 22
                            height: 22
                            radius: 6
                            opacity: noteMa.containsMouse || delMa.containsMouse ? 1 : 0
                            color: delMa.containsMouse ? Qt.alpha(Theme.hot, 0.16) : Qt.alpha(Theme.hot, 0)

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 150
                                }
                            }
                            Behavior on color {
                                ColorAnimation {
                                    duration: 150
                                }
                            }

                            BarText {
                                anchors.centerIn: parent
                                text: Glyph.close
                                font.pixelSize: root.fs - 1
                                color: delMa.containsMouse ? Theme.hot : Theme.dim
                            }

                            MouseArea {
                                id: delMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Notes.remove(Notes.key(root.focusDay), note.modelData.id)
                            }
                        }
                    }
                }

                ColumnLayout {
                    visible: root.adding
                    Layout.fillWidth: true
                    Layout.margins: 6
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Field {
                            id: noteText
                            implicitHeight: 32
                            radius: 8
                            textSize: root.fs - 2
                            placeholder: "Not…"
                            onAccepted: save()
                            input.Keys.onEscapePressed: root.adding = false

                            function save(): void {
                                Notes.add(root.focusDay, noteText.text, noteTime.text);
                                noteText.text = "";
                                noteTime.text = "";
                                root.adding = false;
                            }
                        }

                        Field {
                            id: noteTime
                            Layout.fillWidth: false
                            implicitWidth: 68
                            implicitHeight: 32
                            radius: 8
                            textSize: root.fs - 2
                            placeholder: "SS:DD"
                            onAccepted: noteText.save()
                            input.Keys.onEscapePressed: root.adding = false
                        }
                    }

                    BarText {
                        Layout.fillWidth: true
                        Layout.leftMargin: 2
                        text: "Saat boşsa 09:00'da hatırlatılır · Enter kaydeder · Esc vazgeçer"
                        wrapMode: Text.Wrap
                        font.pixelSize: root.fs - 5
                        weight: 450
                        color: Theme.dim
                    }
                }

                Rectangle {
                    visible: !root.adding
                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: 8
                    color: addMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }

                    BarText {
                        id: addIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40
                        text: "+"
                        font.pixelSize: root.fs + 2
                        weight: 400
                        color: addMa.containsMouse ? root.accent : Theme.dim

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }
                    }

                    BarText {
                        anchors.left: addIcon.right
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${root.picked ? "Bu güne" : "Bugüne"} not ekle`
                        font.pixelSize: root.fs - 3
                        weight: 500
                        color: addMa.containsMouse ? Theme.bright : Theme.text

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }
                    }

                    BarText {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.focusNotes.length === 0
                        text: "Not yok"
                        font.pixelSize: root.fs - 4
                        weight: 450
                        color: Theme.dim
                        opacity: 0.7
                    }

                    MouseArea {
                        id: addMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.adding = true
                    }
                }
            }
        }
    }

    onAddingChanged: if (adding)
        Qt.callLater(() => noteText.input.forceActiveFocus())

    component Step: Rectangle {
        id: step

        required property string text
        property int glyphSize: root.fs
        property int textWeight: 0
        property bool active: true
        signal clicked

        implicitWidth: Math.max(26, stepText.implicitWidth + 12)
        width: implicitWidth
        height: 22
        radius: 6
        scale: stepMa.pressed && step.active ? 0.94 : 1
        color: stepMa.containsMouse && step.active ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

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

        BarText {
            id: stepText
            anchors.centerIn: parent
            text: step.text
            font.pixelSize: step.glyphSize
            weight: step.textWeight
            color: !step.active ? Qt.alpha(Theme.dim, 0.45) : stepMa.containsMouse ? Theme.bright : Theme.text

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }
        }

        MouseArea {
            id: stepMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: step.active
            cursorShape: Qt.PointingHandCursor
            onClicked: step.clicked()
        }
    }
}
