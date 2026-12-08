import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import Quickshell.Hyprland

Item {
    id: root
    anchors.fill: parent

    HyprlandFocusGrab {
        id: grab
        windows: [QsWindow.window]
        active: root.visible && QsWindow.window !== null
    }

    signal closeRequested

    function focusInput() {
        input.forceActiveFocus();
    }

    function launch(entry) {
        if (!entry)
            return;
        entry.execute();
        input.text = "";
        root.closeRequested();
    }

    onVisibleChanged: {
        if (visible) {
            focusInput();
        } else {
            input.text = "";
        }
    }

    Component.onCompleted: focusInput()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 12
            spacing: 10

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

                onTextChanged: list.currentIndex = 0
                onAccepted: root.launch(list.currentItem ? list.currentItem.modelData : null)

                Keys.onEscapePressed: {
                    text = "";
                    root.closeRequested();
                }
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()

                Text {
                    visible: input.text.length === 0
                    text: "Search..."
                    color: Theme.muted
                    font: input.font
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            Text {
                text: list.currentIndex + 1 + '/' + list.count
                color: Theme.muted
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            currentIndex: 0
            keyNavigationWraps: true
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0

            model: ScriptModel {
                values: Applications.search(input.text)
            }

            delegate: Rectangle {
                id: item
                required property var modelData
                required property int index

                width: ListView.view.width
                height: 44
                radius: 8
                color: ListView.isCurrentItem ? Theme.surface : (mouse.containsMouse ? Theme.surfaceHover : "transparent")

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 12

                    Image {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        sourceSize: Qt.size(28, 28)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        source: Quickshell.iconPath(item.modelData.icon, "application-x-executable")
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: item.modelData.name
                            color: Theme.foreground
                            font.pixelSize: 14
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: item.modelData.comment || item.modelData.genericName || ""
                            color: Theme.muted
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.launch(item.modelData)
                }
            }
        }
        Text {
            text: "Press Enter to Select"
            font.pixelSize: 10
            color: Theme.muted
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
        }
    }
}
