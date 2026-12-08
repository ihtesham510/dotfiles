import QtQuick
import Quickshell.Hyprland
import qs

Item {
    id: root
    property alias workspacesContent: content
    implicitWidth: content.width
    implicitHeight: content.height

    readonly property int perPage: 8
    readonly property real pillH: 40

    readonly property real dotSmall: 6
    readonly property real dotSmallHover: 30
    readonly property real dotSmallHoverW: 48
    readonly property real dotSmallHoverH: 30
    readonly property real dotActive: 42
    readonly property real dotActiveHover: 120
    readonly property real gapCollapsed: 12
    readonly property real gapHover: 6
    readonly property real padCollapsed: 18
    readonly property real padHover: 7

    readonly property int animDuration: 280
    readonly property real animOvershoot: 1.2

    readonly property int focusedId: Hyprland.focusedWorkspace?.id ?? -1
    property int page: 0

    readonly property bool isHovered: hover.hovered
    property real expand: isHovered ? 1 : 0

    Behavior on expand {
        NumberAnimation {
            duration: root.animDuration
            easing.type: Easing.OutBack
            easing.overshoot: root.animOvershoot
        }
    }

    function lerp(a: real, b: real, t: real): real {
        return a + (b - a) * t;
    }

    function pageOf(id: int): int {
        return Math.floor((id - 1) / perPage);
    }

    function goTo(id: int): void {
        if (Hyprland.usingLua)
            Hyprland.dispatch(`hl.dsp.focus({ workspace = "${id}" })`);
        else
            Hyprland.dispatch("workspace " + id);
    }

    onFocusedIdChanged: {
        if (focusedId > 0)
            page = pageOf(focusedId);
    }
    Component.onCompleted: {
        if (focusedId > 0)
            page = pageOf(focusedId);
    }

    Rectangle {
        id: content

        readonly property real pad: root.lerp(root.padCollapsed, root.padHover, root.expand)

        width: row.implicitWidth + pad * 2
        height: root.pillH
        radius: height / 2
        color: Theme.background

        HoverHandler {
            id: hover
        }

        Row {
            id: row
            x: content.pad
            height: parent.height
            spacing: root.lerp(root.gapCollapsed, root.gapHover, root.expand)

            Repeater {
                model: root.perPage

                delegate: Item {
                    id: slot
                    required property int index

                    readonly property int wsId: root.page * root.perPage + index + 1
                    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                    readonly property bool occupied: ws !== null && ws.toplevels.values.length > 0
                    readonly property bool focused: wsId === root.focusedId

                    property real sel: focused ? 1 : 0
                    Behavior on sel {
                        NumberAnimation {
                            duration: root.animDuration
                            easing.type: Easing.OutBack
                            easing.overshoot: root.animOvershoot
                        }
                    }

                    width: dot.width
                    height: row.height

                    Rectangle {
                        id: dot
                        anchors.verticalCenter: parent.verticalCenter

                        width: Math.max(4, root.lerp(root.lerp(root.dotSmall, root.dotSmallHoverW, root.expand), root.lerp(root.dotActive, root.dotActiveHover, root.expand), slot.sel))
                        height: Math.max(4, root.lerp(root.dotSmall, root.dotSmallHoverH, root.expand))
                        radius: height / 2

                        color: slot.focused ? Theme.primary : (slot.occupied ? Qt.alpha(Theme.primary, 0.55) : Qt.alpha(Theme.muted, 0.35))
                        Behavior on color {
                            ColorAnimation {
                                duration: root.animDuration
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: slot.wsId
                            font.bold: true
                            font.pixelSize: 14
                            color: slot.focused ? Theme.background : Theme.foreground
                            // fades in with the expansion instead of on its own timer
                            opacity: Math.max(0, Math.min(1, (root.expand - 0.4) / 0.6))
                            visible: opacity > 0
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.expand > 0.6
                        onClicked: root.goTo(slot.wsId)
                    }
                }
            }
        }
    }
}
