import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import qs
import qs.services

Item {
    id: root

    signal closeRequested

    readonly property real cardW: 340
    readonly property real cardH: 160
    readonly property real sideScale: 0.52
    readonly property real gap: 12
    readonly property int animMs: 250

    readonly property real slotW: cardW * sideScale + gap
    readonly property real sideShift: cardW * (1 - sideScale) / 2

    HyprlandFocusGrab {
        windows: [QsWindow.window]
        active: root.visible && QsWindow.window !== null
    }

    function selectCurrent(): void {
        const i = Wallpapers.indexOf(Wallpapers.search(input.text));
        list.currentIndex = i >= 0 ? i : 0;
        list.positionViewAtIndex(list.currentIndex, ListView.Center);
    }

    function apply(entry): void {
        if (!entry)
            return;
        Wallpapers.setCurrent(entry.path);
    }

    onVisibleChanged: {
        if (visible) {
            Wallpapers.sync();
            input.forceActiveFocus();
            selectCurrent();
        } else {
            input.text = "";
        }
    }

    Connections {
        target: Wallpapers
        function onCurrentIndexChanged() {
            root.selectCurrent();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Icon {
                source: Icons.url('search')
                size: 18
                icon_color: Theme.muted
            }

            TextInput {
                id: input
                Layout.fillWidth: true
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.secondary
                selectionColor: Theme.primary
                font.pixelSize: 14
                clip: true
                focus: true

                onTextChanged: Qt.callLater(root.selectCurrent)
                onAccepted: root.apply(list.currentItem ? list.currentItem.modelData : null)

                Keys.onEscapePressed: {
                    text = "";
                    root.closeRequested();
                }
                Keys.onLeftPressed: list.decrementCurrentIndex()
                Keys.onDownPressed: list.decrementCurrentIndex()
                Keys.onUpPressed: list.incrementCurrentIndex()
                Keys.onRightPressed: list.incrementCurrentIndex()

                Text {
                    visible: input.text.length === 0
                    text: "Search wallpapers..."
                    color: Theme.muted
                    font: input.font
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            Text {
                text: list.currentIndex + 1 + "/" + Wallpapers.search(input.text).length
                color: Theme.muted
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: ListView.Horizontal
            clip: true
            spacing: 0
            keyNavigationWraps: true
            boundsBehavior: Flickable.StopAtBounds

            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: (width - root.slotW) / 2
            preferredHighlightEnd: (width + root.slotW) / 2
            highlightMoveDuration: root.animMs

            model: ScriptModel {
                values: Wallpapers.search(input.text)
            }

            delegate: Item {
                id: card
                required property var modelData
                required property int index

                readonly property bool isCurrent: ListView.isCurrentItem
                readonly property bool applied: modelData.path === Wallpapers.current
                readonly property int cur: ListView.view.currentIndex

                property real shift: isCurrent ? 0 : (index > cur ? root.sideShift : -root.sideShift)

                Behavior on shift {
                    NumberAnimation {
                        duration: root.animMs
                        easing.type: Easing.InOutQuad
                    }
                }

                width: root.slotW
                height: ListView.view.height
                z: isCurrent ? 1 : 0

                ClippingRectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: card.shift
                    width: root.cardW
                    height: root.cardH
                    radius: 14
                    color: Theme.surface
                    border.width: card.isCurrent ? 2 : 0
                    border.color: Theme.primary

                    scale: card.isCurrent ? 1 : root.sideScale
                    opacity: card.isCurrent ? 1 : 0.55

                    Behavior on scale {
                        NumberAnimation {
                            duration: root.animMs
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: root.animMs
                        }
                    }

                    Image {
                        anchors.fill: parent
                        source: "file://" + card.modelData.path
                        sourceSize: Qt.size(root.cardW * 2, root.cardH * 2)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (card.isCurrent)
                                root.apply(card.modelData);
                            else
                                list.currentIndex = card.index;
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: list.count === 0
                text: "No wallpapers found"
                color: Theme.muted
                font.pixelSize: 14
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideMiddle
            color: Theme.muted
            font.pixelSize: 13
            text: {
                const item = list.currentItem;
                if (!item)
                    return "";
                return item.modelData.name + (item.applied ? "  ·  applied" : "");
            }
        }
    }
}
