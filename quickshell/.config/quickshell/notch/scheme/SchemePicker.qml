import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.services

Item {
    id: root
    anchors.fill: parent
    focus: true

    signal closeRequested

    readonly property int columns: 3
    readonly property int total: Schemes.schemes.length
    readonly property int rows: Math.ceil(total / columns)
    readonly property real gap: 10

    readonly property real cellW: (area.width - gap * (columns - 1)) / columns
    readonly property real cellH: (area.height - gap * (rows - 1)) / rows

    property int selected: 0
    property bool settled: false

    HyprlandFocusGrab {
        windows: [QsWindow.window]
        active: root.visible && QsWindow.window !== null
        onCleared: root.closeRequested()
    }

    function moveH(step: int): void {
        if (total === 0)
            return;
        selected = (selected + step + total) % total;
    }

    function moveV(step: int): void {
        if (total === 0)
            return;
        let r = Math.floor(selected / columns);
        const c = selected % columns;
        for (let i = 0; i < rows; i++) {
            r = (r + step + rows) % rows;
            const idx = r * columns + c;
            if (idx < total) {
                selected = idx;
                return;
            }
        }
    }

    function choose(i: int): void {
        if (i >= 0 && i < total)
            Schemes.setScheme(Schemes.schemes[i].value);
    }

    onVisibleChanged: {
        if (visible) {
            settled = false;
            selected = Math.max(0, Schemes.schemes.findIndex(v => v.value === Schemes.currentScheme.value));
            forceActiveFocus();
            settleTimer.restart();
        } else {
            settled = false;
        }
    }

    Timer {
        id: settleTimer
        interval: 350
        onTriggered: root.settled = true
    }

    Keys.onLeftPressed: moveH(-1)
    Keys.onRightPressed: moveH(1)
    Keys.onUpPressed: moveV(-1)
    Keys.onDownPressed: moveV(1)
    Keys.onReturnPressed: choose(selected)
    Keys.onEnterPressed: choose(selected)
    Keys.onEscapePressed: closeRequested()

    Item {
        id: area
        anchors.fill: parent
        anchors.margins: 18

        Repeater {
            model: Schemes.schemes
            delegate: Rectangle {
                required property int index
                x: (index % root.columns) * (root.cellW + root.gap)
                y: Math.floor(index / root.columns) * (root.cellH + root.gap)
                width: root.cellW
                height: root.cellH
                radius: 14
                color: Qt.alpha(Theme.surface, 0.5)
            }
        }

        Rectangle {
            x: (root.selected % root.columns) * (root.cellW + root.gap)
            y: Math.floor(root.selected / root.columns) * (root.cellH + root.gap)
            width: root.cellW
            height: root.cellH
            radius: 14
            color: Qt.alpha(Theme.primary, 0.18)
            border.width: 2
            border.color: Theme.primary

            Behavior on x {
                enabled: root.settled
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutBack
                }
            }
            Behavior on y {
                enabled: root.settled
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutBack
                }
            }
        }

        Repeater {
            model: Schemes.schemes
            delegate: Item {
                id: cell
                required property var modelData
                required property int index

                readonly property bool isCurrent: index === root.selected
                readonly property bool applied: modelData.value === Schemes.currentScheme.value

                x: (index % root.columns) * (root.cellW + root.gap)
                y: Math.floor(index / root.columns) * (root.cellH + root.gap)
                width: root.cellW
                height: root.cellH

                Column {
                    anchors.centerIn: parent
                    spacing: 8

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 22
                        source: Icons.url(cell.modelData.icon)
                        scale: cell.isCurrent ? 1.15 : 1
                        Behavior on scale {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutBack
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: cell.modelData.name
                        font.pixelSize: 13
                        font.bold: cell.isCurrent
                        color: cell.isCurrent ? Theme.foreground : Theme.muted
                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 10
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.primary
                    visible: cell.applied
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.selected = cell.index
                    onClicked: root.choose(cell.index)
                }
            }
        }
    }
}
