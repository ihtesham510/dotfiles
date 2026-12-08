import QtQuick
import qs.performancepanel.indicators

Item {
    id: root
    implicitWidth: row.implicitWidth
    implicitHeight: 40

    Row {
        id: row
        spacing: 8
        anchors.fill: root
        leftPadding: 8
        rightPadding: 8
        anchors.verticalCenter: parent.verticalCenter

        CPUIndicator {
            anchors.bottom: row.bottom
            anchors.bottomMargin: 2
        }
        GPUIndicator {
            anchors.bottom: row.bottom
            anchors.bottomMargin: 2
        }
        RAMIndicator {
            anchors.bottom: row.bottom
            anchors.bottomMargin: 2
        }
    }
}
