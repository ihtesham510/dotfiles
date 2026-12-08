import QtQuick
import QtQuick.Shapes
import qs
import qs.services

Item {
    id: root

    property string icon_name: "moon"
    property int progress: 40
    property bool success: false
    property bool danger: false

    property real size: 33
    property real ringWidth: 3.5
    property real ringSpacing: 1
    property real iconSize: 18

    property real arcSpan: 240
    property real gapAngle: 90

    property color ringColor: Theme.primary
    property color trackColor: Qt.alpha(Theme.primary, 0.22)
    property color backgroundColor: Theme.background

    property int animDuration: 280

    readonly property real value: Math.max(0, Math.min(100, progress))
    readonly property real innerSize: Math.max(0, size - 2 * (ringWidth + ringSpacing))
    readonly property real startAngle: gapAngle + (360 - arcSpan) / 2

    implicitWidth: size
    implicitHeight: size

    property real shown: value
    Behavior on shown {
        NumberAnimation {
            duration: root.animDuration
            easing.type: Easing.OutCubic
        }
    }

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 10

        ShapePath {
            strokeColor: root.trackColor
            strokeWidth: root.ringWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.size / 2 - root.ringWidth / 2
                radiusY: root.size / 2 - root.ringWidth / 2
                startAngle: root.startAngle
                sweepAngle: root.arcSpan
            }
        }

        ShapePath {
            strokeColor: root.shown > 0.5 ? root.ringColor : "transparent"
            strokeWidth: root.ringWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.size / 2 - root.ringWidth / 2
                radiusY: root.size / 2 - root.ringWidth / 2
                startAngle: root.startAngle
                sweepAngle: root.arcSpan * root.shown / 100
            }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.innerSize
        height: width
        radius: width / 2
        color: root.backgroundColor

        Icon {
            anchors.centerIn: parent
            source: Icons.url(root.icon_name)
            icon_color: {
                if (root.success) {
                    return Theme.success;
                }
                if (root.danger) {
                    return Theme.danger;
                }
            }
            size: Math.min(root.iconSize, root.innerSize)
        }
    }
}
