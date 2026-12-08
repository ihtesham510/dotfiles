import QtQuick
import qs.components
import qs.services

Item {
    id: root
    implicitHeight: icon.implicitHeight
    implicitWidth: icon.implicitWidth

    readonly property string volume_icon: {
        if (Volume.volumePercent < 20) {
            return 'volume-1';
        }
        if (Volume.volumePercent < 50) {
            return 'volume-2';
        }
        return 'volume-3';
    }

    MetricIcon {
        id: icon
        icon_name: root.volume_icon
        progress: Volume.volumePercent
    }
}
