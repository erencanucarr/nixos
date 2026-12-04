import QtQuick
import Quickshell
import qs.common

BarModule {
    id: root

    required property string screenName

    readonly property bool open: Panels.popup === `tailscale@${root.screenName}`
    readonly property bool exiting: TailscaleData.running && TailscaleData.exitNode !== ""

    selected: open
    onClicked: button => {
        if (button === Qt.RightButton)
            TailscaleData.setUp(!TailscaleData.running);
        else
            Panels.togglePopup("tailscale", root.screenName);
    }

    TailscaleIcon {
        id: icon

        anchors.verticalCenter: parent.verticalCenter
        lit: TailscaleData.running
        color: TailscaleData.running ? (root.hovered || root.open ? Theme.bright : Theme.text) : Theme.dim

        SequentialAnimation on opacity {
            running: TailscaleData.busy
            loops: Animation.Infinite
            onStopped: icon.opacity = 1
            NumberAnimation {
                to: 0.4
                duration: 600
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                to: 1
                duration: 600
                easing.type: Easing.InOutSine
            }
        }
    }

    Rectangle {
        visible: root.exiting
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: exitRow.implicitWidth + 10
        implicitHeight: 16
        radius: 5
        color: Qt.alpha(Theme.bright, 0.08)
        border.width: 1
        border.color: Qt.alpha(Theme.bright, 0.1)

        Row {
            id: exitRow
            anchors.centerIn: parent
            spacing: 3

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: String.fromCodePoint(0xF0054)
                font.pixelSize: Theme.small - 1
                color: Theme.bright
            }

            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: TailscaleData.exitNode
                font.pixelSize: Theme.small
                weight: 600
                color: Theme.bright
            }
        }
    }

    LazyLoader {
        active: root.open

        TailscaleMenu {
            key: "tailscale"
            anchorItem: root
            screenName: root.screenName
            alignRight: true
        }
    }
}
