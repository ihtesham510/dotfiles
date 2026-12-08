import QtQuick
import qs
import qs.services

Item {
    id: root

    property alias controlPanelContent: content
    implicitWidth: content.implicitWidth
    implicitHeight: 40

    readonly property bool isIdle: ControlPanelState.mode === ControlPanelState.Mode.Idle

    readonly property real pillW: pillContent.implicitWidth
    readonly property real pillH: pillContent.implicitHeight

    readonly property real targetW: {
        return root.pillW;
    }
    readonly property real targetH: {
        return root.pillH;
    }
    readonly property real radius: {
        if (isIdle) {
            return content.height / 2;
        }
        return 28;
    }

    Rectangle {
        id: content
        implicitWidth: Math.max(root.pillW, root.targetW)
        implicitHeight: Math.max(root.pillH, root.targetH)
        radius: Math.min(height / 2, root.radius)
        color: Theme.background
        PillContent {
            id: pillContent
            anchors.fill: content
        }
    }
}
