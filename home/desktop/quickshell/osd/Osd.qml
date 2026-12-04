import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.common

PanelWindow {
    id: root

    property string icon: ""
    property real value: 0
    property string label: ""
    property string caption: ""
    property bool alert: false

    property real lastVolume: -1
    property bool lastMuted: false
    property int lastCaps: -1

    readonly property int pillWidth: 340
    readonly property int pillHeight: 64
    readonly property bool meter: root.label === ""
    readonly property real fraction: Math.max(0, Math.min(1, root.value))

    property string glyph: ""
    property real shown: 0

    Behavior on shown {
        NumberAnimation {
            duration: 340
            easing.type: Easing.OutExpo
        }
    }

    function flash(icon: string, value: real, label: string, caption: string, alert: bool): void {
        const fresh = !root.visible || pill.opacity < 0.05;
        const prev = root.glyph;
        root.icon = icon;
        root.label = label;
        root.caption = caption;
        root.alert = alert;
        root.value = value;
        root.shown = root.fraction;
        if (fresh || root.glyph === "") {
            morph.stop();
            root.glyph = icon;
            glyphText.scale = 1;
            glyphText.opacity = 1;
        } else if (icon !== prev) {
            morph.restart();
        }
        leave.stop();
        if (!root.visible) {
            pill.opacity = 0;
            pill.scale = 0.9;
            root.visible = true;
        }
        enter.restart();
        hide.restart();
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
    WlrLayershell.namespace: "ecu-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.bottom: true
    margins.bottom: 120 - 12
    implicitWidth: root.pillWidth + 24
    implicitHeight: root.pillHeight + 24
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: false
    mask: Region {}

    Timer {
        id: hide
        interval: 1500
        onTriggered: leave.restart()
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    property bool sinkReady: false

    onSinkChanged: root.sinkReady = false

    Timer {
        interval: 500
        running: root.sink !== null && !root.sinkReady
        onTriggered: {
            const a = root.sink?.audio;
            root.lastVolume = a ? a.volume : -1;
            root.lastMuted = a ? a.muted : false;
            root.sinkReady = true;
        }
    }

    Connections {
        target: root.sink?.audio ?? null

        function onVolumeChanged(): void {
            root.flashVolume();
        }

        function onMutedChanged(): void {
            root.flashVolume();
        }
    }

    function nodeName(n: var, fallback: string): string {
        return n?.description || n?.nickname || fallback;
    }

    function flashVolume(): void {
        const a = root.sink?.audio;
        if (!a || !root.sinkReady)
            return;

        const changed = root.lastVolume >= 0 && (Math.abs(a.volume - root.lastVolume) > 0.001 || a.muted !== root.lastMuted);
        root.lastVolume = a.volume;
        root.lastMuted = a.muted;
        if (!changed)
            return;

        const pct = Math.round(a.volume * 100);
        root.flash(a.muted ? Glyph.volOff : pct > 66 ? Glyph.volHigh : pct > 33 ? Glyph.volMid : Glyph.volLow, a.muted ? 0 : a.volume, "", root.nodeName(root.sink, "Ses"), a.muted);
    }

    property bool micReady: false

    onSourceChanged: root.micReady = false

    Timer {
        interval: 500
        running: root.source !== null && !root.micReady
        onTriggered: root.micReady = true
    }

    Connections {
        target: root.source?.audio ?? null

        function onMutedChanged(): void {
            if (!root.micReady)
                return;

            const muted = root.source.audio.muted;
            root.flash(muted ? Glyph.micOff : Glyph.mic, 0, muted ? "Mikrofon kapalı" : "Mikrofon açık", root.nodeName(root.source, "Mikrofon"), muted);
        }
    }

    readonly property string capsDir: caps.count > 0 ? caps.get(0, "filePath") : ""

    FolderListModel {
        id: caps

        folder: "file:///sys/class/leds"
        nameFilters: ["*capslock"]
        showFiles: false
        showDotAndDotDot: false
    }

    FileView {
        path: root.capsDir ? root.capsDir + "/brightness" : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const on = parseInt(text()) > 0 ? 1 : 0;
            const changed = root.lastCaps >= 0 && on !== root.lastCaps;
            root.lastCaps = on;
            if (changed)
                root.flash("⇪", 0, on ? "Büyük harf açık" : "Büyük harf kapalı", "Klavye", false);
        }
    }

    ParallelAnimation {
        id: enter

        NumberAnimation {
            target: pill
            property: "opacity"
            to: 1
            duration: 260
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pill
            property: "scale"
            to: 1
            duration: 420
            easing.type: Easing.OutExpo
        }
    }

    SequentialAnimation {
        id: leave

        ParallelAnimation {
            NumberAnimation {
                target: pill
                property: "opacity"
                to: 0
                duration: 320
                easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: pill
                property: "scale"
                to: 0.96
                duration: 320
                easing.type: Easing.InOutCubic
            }
        }
        ScriptAction {
            script: root.visible = false
        }
    }

    SequentialAnimation {
        id: morph

        ParallelAnimation {
            NumberAnimation {
                target: glyphText
                property: "scale"
                to: 0.55
                duration: 90
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: glyphText
                property: "opacity"
                to: 0
                duration: 90
            }
        }
        ScriptAction {
            script: root.glyph = root.icon
        }
        ParallelAnimation {
            NumberAnimation {
                target: glyphText
                property: "scale"
                to: 1
                duration: 260
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: glyphText
                property: "opacity"
                to: 1
                duration: 160
            }
        }
    }

    Rectangle {
        id: pill

        anchors.centerIn: parent
        width: root.pillWidth
        height: root.pillHeight
        radius: height / 2
        color: Theme.raised
        border.width: 1
        border.color: root.alert ? Qt.alpha(Theme.hot, 0.32) : Theme.edge
        opacity: 0

        Behavior on border.color {
            ColorAnimation {
                duration: 200
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            z: -1
            radius: height / 2
            color: "transparent"
            border.width: 1
            border.color: Theme.ring
        }

        Rectangle {
            id: badge

            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: root.alert ? Qt.alpha(Theme.hot, 0.14) : Theme.hoverRaised
            border.width: 1
            border.color: root.alert ? Qt.alpha(Theme.hot, 0.4) : Theme.edge

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
            Behavior on border.color {
                ColorAnimation {
                    duration: 200
                }
            }

            BarText {
                id: glyphText

                anchors.centerIn: parent
                text: root.glyph
                font.pixelSize: 20
                color: root.alert ? Theme.hot : Theme.bright

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }
        }

        Item {
            id: readout

            anchors.right: parent.right
            anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            visible: root.meter
            width: root.alert ? mutedTag.implicitWidth : Math.max(52, pct.implicitWidth + pctSign.implicitWidth + 2)
            height: 34

            BarText {
                id: pct

                visible: !root.alert
                anchors.right: pctSign.left
                anchors.rightMargin: 2
                anchors.baseline: parent.bottom
                anchors.baselineOffset: -6
                text: Math.round(root.shown * 100 + Math.max(0, root.value - 1) * 100)
                font.pixelSize: 30
                font.letterSpacing: -1.2
                weight: 300
                color: Theme.bright
            }

            BarText {
                id: pctSign

                visible: !root.alert
                anchors.right: parent.right
                anchors.baseline: pct.baseline
                text: "%"
                font.pixelSize: 11
                weight: 560
                color: Theme.dim
            }

            BarText {
                id: mutedTag

                visible: root.alert
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "SESSİZ"
                font.pixelSize: 10
                font.letterSpacing: 1
                weight: 650
                color: Theme.hot
            }
        }

        ColumnLayout {
            anchors.left: badge.right
            anchors.leftMargin: 14
            anchors.right: root.meter ? readout.left : parent.right
            anchors.rightMargin: root.meter ? 16 : 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.meter ? 9 : 3

            BarText {
                Layout.fillWidth: true
                text: root.caption
                elide: Text.ElideRight
                font.pixelSize: 11
                weight: 520
                color: Theme.dim
            }

            Track {
                Layout.fillWidth: true
                visible: root.meter
                fill: root.shown
                muted: root.alert
            }

            BarText {
                Layout.fillWidth: true
                visible: !root.meter
                text: root.label
                elide: Text.ElideRight
                font.pixelSize: Theme.menuSize
                font.letterSpacing: -0.2
                weight: 560
                color: root.alert ? Theme.hot : Theme.bright
            }
        }
    }

    component Track: Item {
        id: tr

        property real fill: 0
        property bool muted: false
        readonly property real cx: tr.width * tr.fill

        implicitHeight: 14

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 8
            radius: 4
            color: tr.muted ? Qt.alpha(Theme.hot, 0.16) : Qt.alpha(Theme.bright, 0.08)

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }

            Rectangle {
                visible: tr.fill > 0.002
                width: Math.max(parent.height, tr.cx)
                height: parent.height
                radius: height / 2
                color: Theme.bright
            }
        }

        Rectangle {
            visible: tr.muted
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 3
            anchors.rightMargin: 3
            height: 1
            color: Qt.alpha(Theme.hot, 0.55)
        }

        Rectangle {
            visible: !tr.muted && tr.fill > 0.002
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(tr.width - width, tr.cx - width / 2))
            width: 14
            height: 14
            radius: 7
            color: Theme.bright
            border.width: 2
            border.color: Qt.alpha(Theme.ground, 0.55)
        }
    }
}
