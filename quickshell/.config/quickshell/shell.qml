import Quickshell
import qs.notch
import qs.services
import qs.workspaces
import qs.controlpanel
import qs.performancepanel
import QtQuick

Scope {
    id: root
    PanelWindow {
        id: bar
        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: 800
        exclusiveZone: 50
        color: "transparent"
        mask: Region {
            Region {
                item: notch.notchContent
            }
            Region {
                item: workspaces.workspacesContent
            }
            Region {
                item: controlPanel.controlPanelContent
            }
        }
        Notch {
            id: notch
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 10
        }
        WorkSpaces {
            id: workspaces
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 10
            anchors.leftMargin: 10
        }
        Row {
            id: right_row
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            PerformancePanel {}
            ControlPanel {}
        }
    }
    StateHandler {}
}
