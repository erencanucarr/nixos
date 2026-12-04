import QtQuick
import QtQuick.Layouts
import qs.common

Popup {
    id: root

    readonly property int fs: Theme.menuSize
    readonly property int wt: Theme.menuWeight
    readonly property int inner: root.contentWidth - 28
    readonly property int count: Notifs.history.length

    property var expanded: ({})

    readonly property var groups: {
        const order = [];
        const byApp = {};
        for (const n of Notifs.history) {
            const app = n.appName || "Bildirim";
            if (!byApp[app]) {
                byApp[app] = [];
                order.push(app);
            }
            byApp[app].push(n);
        }
        return order.map(app => ({
                    app,
                    items: byApp[app]
                }));
    }

    function toggleGroup(app: string): void {
        const next = Object.assign({}, root.expanded);
        next[app] = !next[app];
        root.expanded = next;
    }

    function clearGroup(items: var): void {
        for (const n of items)
            n.dismiss();
    }

    Component.onCompleted: Notifs.popups = []

    contentWidth: 392
    contentHeight: body.implicitHeight + 28

    Behavior on contentHeight {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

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
                color: Notifs.dnd ? Qt.alpha(Theme.bright, 0.12) : Theme.hoverRaised
                border.width: 1
                border.color: Notifs.dnd ? Qt.alpha(Theme.bright, 0.35) : Theme.edge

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
                    text: Notifs.dnd ? Glyph.bellOff : root.count > 0 ? Glyph.bellBadge : Glyph.bell
                    font.pixelSize: 19
                    color: Notifs.dnd ? Theme.bright : root.count > 0 ? Theme.bright : Theme.dim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                BarText {
                    text: "Bildirimler"
                    font.pixelSize: root.fs + 1
                    weight: 650
                    color: Theme.bright
                }

                BarText {
                    Layout.fillWidth: true
                    text: root.count === 0 ? "Yeni bildirim yok" : root.groups.length > 1 ? `${root.count} bildirim  ·  ${root.groups.length} uygulama` : `${root.count} bildirim`
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: root.count === 0
            implicitHeight: 150
            radius: 12
            color: Qt.alpha(Theme.ground, 0.45)
            border.width: 1
            border.color: Theme.edge

            Column {
                anchors.centerIn: parent
                spacing: 6

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 44
                    height: 44
                    radius: 22
                    color: Theme.hoverRaised
                    border.width: 1
                    border.color: Theme.edge

                    BarText {
                        anchors.centerIn: parent
                        text: String.fromCodePoint(0xF009E)
                        font.pixelSize: 20
                        color: Theme.dim
                    }
                }

                Item {
                    width: 1
                    height: 4
                }

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Her şey sessiz"
                    font.pixelSize: root.fs - 1
                    weight: 620
                    color: Theme.text
                }

                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Notifs.dnd ? "Rahatsız etme açık, yalnızca acil olanlar görünür" : "Yeni bildirimler burada toplanır"
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }
            }
        }

        Flickable {
            id: flick

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(list.implicitHeight, 560)
            visible: root.count > 0
            clip: true
            contentHeight: list.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: list

                width: flick.width
                spacing: 8

                Repeater {
                    model: root.groups

                    delegate: Rectangle {
                        id: group

                        required property var modelData

                        readonly property bool open: root.expanded[modelData.app] === true
                        readonly property int extra: modelData.items.length - 1
                        readonly property var first: modelData.items[0]

                        width: list.width
                        implicitHeight: gcol.implicitHeight + 8
                        height: implicitHeight
                        radius: 12
                        color: Qt.alpha(Theme.ground, 0.45)
                        border.width: 1
                        border.color: Theme.edge
                        clip: true

                        Behavior on height {
                            NumberAnimation {
                                duration: 220
                                easing.type: Easing.OutCubic
                            }
                        }

                        Column {
                            id: gcol

                            x: 4
                            y: 4
                            width: parent.width - 8

                            Item {
                                width: parent.width
                                height: 34

                                NotifCard.Avatar {
                                    id: groupIcon
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: 20
                                    corner: 6
                                    app: group.modelData.app
                                    rawIcon: group.first?.appIcon ?? ""
                                    entry: group.first?.desktopEntry ?? ""
                                }

                                BarText {
                                    id: groupName
                                    anchors.left: groupIcon.right
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, parent.width - 200)
                                    text: group.modelData.app
                                    elide: Text.ElideRight
                                    font.pixelSize: root.fs - 2
                                    weight: 620
                                    color: Theme.text
                                }

                                Rectangle {
                                    visible: group.extra > 0
                                    anchors.left: groupName.right
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitWidth: Math.max(18, countText.implicitWidth + 10)
                                    implicitHeight: 18
                                    radius: 9
                                    color: Theme.selRaised

                                    BarText {
                                        id: countText
                                        anchors.centerIn: parent
                                        text: group.modelData.items.length
                                        font.pixelSize: root.fs - 5
                                        weight: 650
                                        color: Theme.text
                                    }
                                }

                                Row {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 14

                                    TextLink {
                                        visible: group.extra > 0
                                        text: group.open ? "Daralt" : `+${group.extra} daha`
                                        tone: Theme.bright
                                        onClicked: root.toggleGroup(group.modelData.app)
                                    }

                                    TextLink {
                                        text: "Temizle"
                                        tone: Theme.dim
                                        hoverTone: Theme.hot
                                        onClicked: root.clearGroup(group.modelData.items)
                                    }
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
                                id: cards

                                model: group.open ? group.modelData.items : group.modelData.items.slice(0, 1)

                                delegate: NotifCard {
                                    id: card

                                    required property var modelData
                                    required property int index

                                    width: gcol.width
                                    notif: modelData
                                    flat: true
                                    showAge: true
                                    showApp: false
                                    last: card.index === cards.count - 1
                                    onDismissed: card.modelData.dismiss()
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 12
            color: Qt.alpha(Theme.ground, 0.45)
            border.width: 1
            border.color: Theme.edge

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 8
                color: dndMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
            }

            Rectangle {
                id: dndIcon
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                radius: 7
                color: Notifs.dnd ? Qt.alpha(Theme.bright, 0.14) : Theme.selRaised

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                BarText {
                    anchors.centerIn: parent
                    text: String.fromCodePoint(0xF0594)
                    font.pixelSize: root.fs - 1
                    color: Notifs.dnd ? Theme.bright : Theme.text
                }
            }

            Column {
                anchors.left: dndIcon.right
                anchors.leftMargin: 10
                anchors.right: dndToggle.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                BarText {
                    text: "Rahatsız etme"
                    font.pixelSize: root.fs - 2
                    weight: 560
                    color: Theme.text
                }

                BarText {
                    width: parent.width
                    text: Notifs.dnd ? "Yalnızca acil bildirimler gösterilir" : "Tüm bildirimler gösterilir"
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 4
                    weight: 500
                    color: Theme.dim
                }
            }

            MouseArea {
                id: dndMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifs.setDnd(!Notifs.dnd)
            }

            Toggle {
                id: dndToggle
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                on: Notifs.dnd
                onToggled: Notifs.setDnd(!Notifs.dnd)
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: root.count > 0
            implicitHeight: 34
            radius: 10
            color: clearMa.containsMouse ? Qt.alpha(Theme.hot, 0.1) : Qt.alpha(Theme.hot, 0)

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }

            BarText {
                anchors.centerIn: parent
                text: `${String.fromCodePoint(0xF0A7A)}  Tümünü temizle`
                font.pixelSize: root.fs - 3
                weight: 600
                color: clearMa.containsMouse ? Theme.hot : Theme.dim

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
            }

            MouseArea {
                id: clearMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifs.clearAll()
            }
        }
    }

    component TextLink: BarText {
        id: link

        property color tone: Theme.bright
        property color hoverTone: Theme.dim
        signal clicked

        font.pixelSize: Theme.menuSize - 4
        weight: 650
        color: linkMa.containsMouse ? link.hoverTone : link.tone

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }

        MouseArea {
            id: linkMa
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: link.clicked()
        }
    }
}
