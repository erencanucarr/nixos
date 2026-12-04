import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.common
import qs.tailscale

Rectangle {
    id: root

    required property var notif
    property bool showAge: false
    property int lifetime: 0
    property bool showApp: true
    property bool flat: false
    property bool last: false
    property bool paused: false
    property real contentOpacity: 1
    property real shade: 0

    signal dismissed
    signal expired

    readonly property int fs: Theme.menuSize
    readonly property int pad: root.flat ? 10 : 14
    readonly property int iconSize: root.flat ? 32 : 36
    readonly property bool hovered: hover.hovered

    property string app: notif?.appName || "Bildirim"
    property string rawIcon: notif?.appIcon ?? ""
    property string entry: notif?.desktopEntry ?? ""
    property string picture: notif?.image ?? ""
    property string summary: notif?.summary ?? ""
    property string body: notif?.body ?? ""
    property bool critical: notif?.urgency === NotificationUrgency.Critical
    property var actionList: (notif?.actions ?? []).map(a => ({
                text: a.text,
                identifier: a.identifier,
                action: a
            }))
    property string age: root.showAge && root.notif ? Notifs.age(root.notif) : "şimdi"

    readonly property var defaultAction: root.actionList.find(a => a.identifier === "default") ?? null
    readonly property var otherActions: root.actionList.filter(a => a.identifier !== "default")
    readonly property bool showAvatar: !root.flat || (root.picture !== "" && avatar.hasPicture)
    readonly property real naturalHeight: Math.max(col.implicitHeight, root.showAvatar ? root.iconSize : 0) + 2 * root.pad

    property real remaining: 1

    function freeze(): void {
        root.app = root.app;
        root.rawIcon = root.rawIcon;
        root.entry = root.entry;
        root.picture = root.picture;
        root.summary = root.summary;
        root.body = root.body;
        root.critical = root.critical;
        root.actionList = root.actionList;
        root.age = root.age;
    }

    function invoke(a: var): void {
        if (a?.action)
            a.action.invoke();
    }

    implicitWidth: 356
    implicitHeight: root.naturalHeight
    radius: root.flat ? 8 : 12
    color: root.flat ? (root.hovered ? Theme.hoverRaised : Qt.alpha(Theme.hoverRaised, 0)) : (root.hovered ? Theme.hoverRaised : Theme.raised)
    border.width: root.flat ? 0 : 1
    border.color: root.critical ? Qt.alpha(Theme.hot, 0.45) : Theme.edge

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    NumberAnimation on remaining {
        from: 1
        to: 0
        duration: Math.max(1, root.lifetime)
        running: root.lifetime > 0 && root.visible
        paused: running && (root.hovered || root.paused)
        onFinished: root.expired()
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: e => {
            if (e.button === Qt.MiddleButton)
                root.notif?.dismiss();
            else if (root.defaultAction)
                root.invoke(root.defaultAction);
            else
                root.dismissed();
        }
    }

    Rectangle {
        visible: root.critical
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            leftMargin: root.flat ? 0 : 1
            topMargin: root.flat ? 10 : 14
            bottomMargin: root.flat ? 10 : 14
        }
        width: 3
        radius: 1.5
        color: Theme.hot
        opacity: root.contentOpacity
    }

    Rectangle {
        visible: root.flat && !root.last
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        height: 1
        color: Qt.alpha(Theme.edge, 0.8)
        opacity: root.hovered ? 0 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: 140
            }
        }
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: root.contentOpacity

        Avatar {
            id: avatar

            visible: root.showAvatar
            x: root.pad
            y: root.pad
            size: root.iconSize
            corner: root.flat ? 8 : 10
            app: root.app
            rawIcon: root.rawIcon
            entry: root.entry
            picture: root.picture
            critical: root.critical
        }

        Column {
            id: col

            anchors {
                left: root.showAvatar ? avatar.right : parent.left
                right: parent.right
                top: parent.top
                leftMargin: root.showAvatar ? 12 : root.pad
                rightMargin: root.pad
                topMargin: root.pad - 1
            }
            spacing: 2

            Item {
                width: parent.width
                height: root.showApp ? 18 : 0
                visible: root.showApp

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, col.width - 110)
                        text: root.app
                        elide: Text.ElideRight
                        font.pixelSize: root.fs - 3
                        weight: 560
                        color: Theme.dim
                    }

                    Rectangle {
                        visible: root.critical
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: urgentText.implicitWidth + 12
                        implicitHeight: 16
                        radius: 8
                        color: Qt.alpha(Theme.hot, 0.14)

                        BarText {
                            id: urgentText
                            anchors.centerIn: parent
                            text: "Acil"
                            font.pixelSize: root.fs - 5
                            weight: 650
                            color: Theme.hot
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: Math.max(title.implicitHeight, root.showApp ? 0 : 18)
                visible: root.summary !== "" || !root.showApp

                BarText {
                    id: title
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.rightMargin: root.showApp ? 0 : 52
                    text: root.summary
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.pixelSize: root.fs - 1
                    weight: 620
                    color: Theme.bright
                }
            }

            BarText {
                width: parent.width
                visible: text !== ""
                text: root.body
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: root.flat ? 3 : 4
                elide: Text.ElideRight
                font.pixelSize: root.fs - 2
                weight: 450
                lineHeight: 1.12
                color: Qt.alpha(Theme.text, 0.82)
                linkColor: Theme.bright
            }

            Item {
                width: 1
                height: 8
                visible: root.otherActions.length > 0
            }

            Row {
                width: parent.width
                visible: root.otherActions.length > 0
                spacing: 6

                Repeater {
                    model: root.otherActions

                    delegate: Rectangle {
                        id: action

                        required property var modelData
                        required property int index

                        readonly property bool primary: index === 0

                        width: (parent.width - 6 * (root.otherActions.length - 1)) / root.otherActions.length
                        height: 28
                        radius: 8
                        color: action.primary ? (actionMa.containsMouse ? Qt.alpha(Theme.bright, 0.86) : Theme.bright) : actionMa.containsMouse ? Theme.hoverRaised : Qt.alpha(Theme.ground, 0.45)
                        border.width: 1
                        border.color: action.primary ? Theme.bright : Theme.edge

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
                            width: parent.width - 14
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: action.modelData.text
                            font.pixelSize: root.fs - 3
                            weight: 620
                            color: action.primary ? Theme.ground : actionMa.containsMouse ? Theme.bright : Theme.text

                            Behavior on color {
                                ColorAnimation {
                                    duration: 140
                                }
                            }
                        }

                        MouseArea {
                            id: actionMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.invoke(action.modelData)
                        }
                    }
                }
            }
        }

        BarText {
            anchors.right: parent.right
            anchors.rightMargin: root.pad
            y: root.pad + (root.showApp ? 0 : 1)
            text: root.age
            font.pixelSize: root.fs - 4
            weight: 520
            color: Theme.dim
            opacity: root.hovered ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: root.pad - 6
            y: root.pad - 5
            width: 24
            height: 24
            radius: 7
            color: closeMa.containsMouse ? Theme.selRaised : Qt.alpha(Theme.selRaised, 0)
            opacity: root.hovered ? 1 : 0
            scale: root.hovered ? 1 : 0.85

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
            Behavior on scale {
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

            BarText {
                anchors.centerIn: parent
                text: Glyph.close
                font.pixelSize: root.fs
                color: closeMa.containsMouse ? Theme.bright : Theme.dim

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
            }

            MouseArea {
                id: closeMa
                anchors.fill: parent
                hoverEnabled: true
                enabled: root.hovered
                cursorShape: Qt.PointingHandCursor
                onClicked: root.notif?.dismiss()
            }
        }
    }

    Rectangle {
        visible: root.lifetime > 0 && !root.flat
        anchors {
            left: parent.left
            bottom: parent.bottom
            leftMargin: 12
            bottomMargin: 1
        }
        width: (parent.width - 24) * root.remaining
        height: 2
        radius: 1
        color: root.critical ? Qt.alpha(Theme.hot, 0.7) : Qt.alpha(Theme.text, root.hovered || root.paused ? 0.14 : 0.3)
        opacity: root.contentOpacity

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.shade > 0
        radius: root.radius
        color: Qt.alpha(Theme.ground, root.shade)
    }

    component Avatar: Item {
        id: av

        property string app
        property string rawIcon
        property string entry
        property string picture
        property bool critical: false
        property int size: 36
        property int corner: 10
        readonly property bool hasPicture: av.picture !== "" && pictureImage.status === Image.Ready

        readonly property string key: av.app.toLowerCase()
        readonly property var aliases: ({
                "discord": "equibop",
                "vesktop": "equibop",
                "webcord": "equibop"
            })
        readonly property var glyphs: ({
                "ekran görüntüsü": 0xF0100,
                "ekran kaydı": 0xF044A,
                "kulaklık": 0xF02CE,
                "notify-send": 0xF009A
            })
        readonly property bool tailscale: av.key === "tailscale"
        readonly property string iconSource: {
            const raw = av.rawIcon;
            if (raw.startsWith("/"))
                return `file://${raw}`;
            if (raw.startsWith("file://") || raw.startsWith("image://"))
                return raw;
            const found = DesktopEntries.heuristicLookup(av.entry || av.aliases[av.key] || av.app);
            for (const name of [raw, found?.icon, av.aliases[av.key], av.key]) {
                const path = name ? Quickshell.iconPath(name, true) : "";
                if (path)
                    return path;
            }
            return "";
        }
        readonly property var tints: [Theme.text, Theme.green, Theme.blue, Theme.magenta, Theme.cyan]
        readonly property color tint: {
            if (av.critical)
                return Theme.hot;
            let h = 0;
            for (const c of av.app)
                h = (h * 31 + c.charCodeAt(0)) >>> 0;
            return av.tints[h % av.tints.length];
        }

        implicitWidth: av.size
        implicitHeight: av.size
        width: av.size
        height: av.size

        Rectangle {
            anchors.fill: parent
            radius: av.corner
            color: av.tailscale ? Theme.selRaised : Qt.alpha(av.tint, 0.1)
            border.width: 1
            border.color: av.tailscale ? Theme.edge : Qt.alpha(av.tint, 0.2)
            visible: !pictureClip.visible && !avIcon.visible

            TailscaleIcon {
                visible: av.tailscale
                anchors.centerIn: parent
                dot: Math.max(3, Math.round(av.size / 7))
                color: Theme.bright
            }

            BarText {
                visible: !av.tailscale
                anchors.centerIn: parent
                text: av.glyphs[av.key] ? String.fromCodePoint(av.glyphs[av.key]) : av.app.charAt(0).toUpperCase()
                font.pixelSize: Math.round(av.size * 0.45)
                weight: 650
                color: av.tint
            }
        }

        ClippingRectangle {
            id: pictureClip

            anchors.fill: parent
            radius: av.corner
            color: "transparent"
            visible: av.hasPicture

            Image {
                id: pictureImage
                anchors.fill: parent
                source: av.picture
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(av.size * 2, av.size * 2)
                asynchronous: true
                cache: false
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: pictureClip.visible
            radius: av.corner
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Theme.bright, 0.08)
        }

        IconImage {
            id: avIcon

            anchors.centerIn: parent
            implicitSize: av.size - Math.round(av.size / 6)
            source: av.iconSource
            visible: !pictureClip.visible && av.iconSource !== "" && status === Image.Ready
        }

        Rectangle {
            visible: av.size >= 30 && pictureClip.visible && av.iconSource !== "" && !/^image:\/\/icon\/[^/]/.test(av.picture)
            anchors {
                right: parent.right
                bottom: parent.bottom
                rightMargin: -4
                bottomMargin: -4
            }
            width: 18
            height: 18
            radius: 9
            color: Theme.raised
            border.width: 1
            border.color: Theme.edge

            IconImage {
                anchors.centerIn: parent
                implicitSize: 12
                source: av.iconSource
            }
        }
    }
}
