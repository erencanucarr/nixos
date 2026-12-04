import QtQuick

Rectangle {
    id: root

    property bool selected: false
    property int minWidth: 0
    property bool bordered: true
    default property alias content: row.data

    signal clicked(int button)
    signal scrolled(int delta)

    readonly property bool hovered: area.containsMouse
    readonly property bool pressed: area.pressed

    implicitWidth: Math.max(minWidth, implicitHeight + 4, row.implicitWidth + 2 * (Theme.pad - 1))
    implicitHeight: Theme.barHeight - 2 * Theme.gap

    radius: bordered ? Theme.radius + 2 : 0
    color: bordered ? Theme.card : "transparent"
    border.width: bordered ? 1 : 0
    border.color: Theme.edge

    data: [
        Item {
            id: body
            anchors.fill: parent
            scale: root.pressed ? 0.97 : 1

            Behavior on scale {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutExpo
                }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: Theme.radius
                color: root.selected ? Qt.alpha(Theme.bright, 0.11) : root.hovered ? Qt.alpha(Theme.bright, 0.06) : Qt.alpha(Theme.bright, 0)

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 6
            }
        },

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: e => root.clicked(e.button)
            onWheel: e => root.scrolled(e.angleDelta.y)
        }
    ]
}
