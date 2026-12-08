import QtQuick
import qs.components
import qs.services

Item {
    id: root
    implicitHeight: icon.implicitHeight
    implicitWidth: icon.implicitWidth
    visible: Brightness.available

    readonly property string birghtness_icon: {
        if (Brightness.percent < 20) {
            return 'sum-dim';
        }
        if (Brightness.percent < 50) {
            return 'sum-medium';
        }
        return 'sum-full';
    }

    MetricIcon {
        id: icon
        icon_name: root.birghtness_icon
        progress: Brightness.percent
    }
}
