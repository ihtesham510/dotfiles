import QtQuick
import qs.controlpanel.indicators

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

        NetworkIndicator {
            anchors.verticalCenter: row.verticalCenter
        }
        VolumeIndicator {
            anchors.bottom: row.bottom
            anchors.bottomMargin: 2
        }
        BrightnessIndicator {
            anchors.bottom: row.bottom
            anchors.bottomMargin: 2
        }
        MicIndicator {
            anchors.bottom: row.bottom
            anchors.bottomMargin: 2
        }
    }
}
