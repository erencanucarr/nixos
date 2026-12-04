import QtQuick
import Quickshell
import qs.common

BarModule {
    id: root

    required property string screenName

    visible: WeatherData.ready
    readonly property bool open: Panels.popup === `weather@${root.screenName}`
    readonly property string temp: {
        const t = WeatherData.current.temp;
        return t === null || t === undefined ? "–" : `${String(t).replace("-", "−")}°`;
    }

    selected: open

    onClicked: button => {
        if (button === Qt.MiddleButton)
            WeatherData.refresh();
        else
            Panels.togglePopup("weather", root.screenName);
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        opacity: WeatherData.failed ? 0.55 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        Swap {
            value: WeatherData.glyph
            font.pixelSize: Theme.size + 2
            color: Theme.text
        }

        Swap {
            value: root.temp
            font.pixelSize: Theme.size
            weight: 600
            color: Theme.bright
        }
    }

    LazyLoader {
        active: root.open

        WeatherMenu {
            key: "weather"
            anchorItem: root
            screenName: root.screenName
        }
    }

    component Swap: BarText {
        id: swap

        required property string value

        anchors.verticalCenter: parent.verticalCenter
        Component.onCompleted: text = value
        onValueChanged: if (text === "")
            text = value;
        else
            fade.restart()

        SequentialAnimation {
            id: fade

            NumberAnimation {
                target: swap
                property: "opacity"
                to: 0
                duration: 90
                easing.type: Easing.InCubic
            }
            ScriptAction {
                script: swap.text = swap.value
            }
            NumberAnimation {
                target: swap
                property: "opacity"
                to: 1
                duration: 200
                easing.type: Easing.OutExpo
            }
        }
    }
}
