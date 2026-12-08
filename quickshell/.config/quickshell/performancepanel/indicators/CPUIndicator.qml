import QtQuick
import qs.components
import qs.services

Item {
    id: root
    implicitHeight: icon.implicitHeight
    implicitWidth: icon.implicitWidth

    MetricIcon {
        id: icon
        icon_name: "cpu"
        progress: Performance.cpuUsagePercent
    }
}
