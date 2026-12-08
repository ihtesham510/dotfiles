import QtQuick
import qs.notch.launcher
import qs.services
import qs
import qs.notch.wallpaper
import qs.notch.scheme

Item {
    id: root
    property alias notchContent: content

    readonly property bool clockOpen: NotchState.mode === NotchState.Mode.Clock
    readonly property bool launcherOpen: NotchState.mode === NotchState.Mode.Launcher
    readonly property bool wallpOpen: NotchState.mode === NotchState.Mode.WallpaperPicker
    readonly property bool schemepOpen: NotchState.mode === NotchState.Mode.SchemePicker

    readonly property real pillW: 120
    readonly property real pillH: 40
    readonly property real hoverW: 160
    readonly property real hoverH: 50
    readonly property real launcherW: 550
    readonly property real launcherH: 510
    readonly property real wallpH: 300
    readonly property real wallpW: 700
    readonly property real schemepH: 500
    readonly property real schemepW: 500

    readonly property real targetW: {
        if (root.launcherOpen) {
            return root.launcherW;
        }
        if (root.wallpOpen) {
            return root.wallpW;
        }
        if (root.schemepOpen) {
            return root.schemepW;
        }
        return root.pillW;
    }
    readonly property real targetH: {
        if (root.launcherOpen) {
            return root.launcherH;
        }
        if (root.wallpOpen) {
            return root.wallpH;
        }
        if (root.schemepOpen) {
            return root.schemepH;
        }
        return root.pillH;
    }
    readonly property real radius: {
        if (clockOpen) {
            return content.height / 2;
        }
        return 34;
    }

    Rectangle {
        id: content

        readonly property bool pillHovered: hover.hovered && root.clockOpen

        property real animW: pillHovered ? root.hoverW : root.targetW
        property real animH: pillHovered ? root.hoverH : root.targetH
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

        width: Math.max(root.pillW, animW)
        height: Math.max(root.pillH, animH)
        radius: Math.min(height / 2, root.radius)
        color: Theme.background
        clip: true

        function panelOpacity(active: bool, targetH: real): real {
            if (!active)
                return 0;
            const p = Math.max(0, Math.min(1, (height - root.hoverH) / (targetH - root.hoverH)));
            return Math.max(0, Math.min(1, (p - 0.3) / 0.5));
        }

        Behavior on animW {
            NumberAnimation {
                duration: 280
                easing.type: Easing.OutBack
                easing.overshoot: 1.2
            }
        }
        Behavior on animH {
            NumberAnimation {
                duration: 280
                easing.type: Easing.OutBack
                easing.overshoot: 1.2
            }
        }
        Behavior on radius {
            NumberAnimation {
                duration: root.clockOpen ? 0 : 280
            }
        }

        HoverHandler {
            id: hover
        }

        Clock {
            id: clock
            anchors.centerIn: parent
            opacity: root.clockOpen ? 1 : 0
            visible: opacity > 0
        }

        Launcher {
            id: launcher
            onCloseRequested: {
                NotchState.close();
            }
            anchors.top: parent.top
            anchors.fill: parent
            width: root.launcherW
            height: root.launcherH
            opacity: content.panelOpacity(root.launcherOpen, root.launcherH)
            visible: opacity > 0
        }
        WallpaperPicker {
            id: wallpaper_picker
            onCloseRequested: {
                NotchState.close();
            }
            anchors.top: parent.top
            anchors.fill: parent
            width: root.wallpW
            height: root.wallpH
            opacity: content.panelOpacity(root.wallpOpen, root.wallpH)
            visible: opacity > 0
        }
        SchemePicker {
            id: scheme_picker
            onCloseRequested: {
                NotchState.close();
            }
            anchors.top: parent.top
            anchors.fill: parent
            width: root.schemepW
            height: root.schemepH
            opacity: content.panelOpacity(root.schemepOpen, root.schemepH)
            visible: opacity > 0
        }
    }
}
