// Clock.qml: just text, no size, no hover, no background
import QtQuick
import qs
import qs.services

Text {
    text: Qt.formatDateTime(ClockService.date, "hh:mm AP")
    color: Theme.foreground
    font.pixelSize: 16
    font.bold: true
}
