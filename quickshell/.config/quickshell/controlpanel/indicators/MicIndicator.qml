import QtQuick
import qs.components
import qs.services

Item {
    id: root
    implicitHeight: icon.implicitHeight
    implicitWidth: icon.implicitWidth

    readonly property string mic_icon: Volume.isMuted ? 'mic-off' : 'mic-on'

    MetricIcon {
        id: icon
        icon_name: root.mic_icon
        progress: Volume.micPercent
    }
}
