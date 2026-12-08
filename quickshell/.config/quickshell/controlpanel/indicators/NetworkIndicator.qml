import QtQuick
import qs
import qs.services

Item {
    id: root
    implicitHeight: 30
    implicitWidth: 30
    readonly property string network_icon: {
        if (Network.isWifi) {
            if (!Network.hasInternet) {
                return 'wifi-no-internet';
            }
            if (Network.signalStrength < 20) {
                return 'wifi-bar-0';
            }
            if (Network.signalStrength < 40) {
                return 'wifi-bar-1';
            }
            if (Network.signalStrength < 60) {
                return 'wifi-bar-2';
            }
            if (Network.signalStrength < 80) {
                return 'wifi-bar-3';
            }
            if (Network.signalStrength < 100) {
                return 'wifi-bar-4';
            }
        }
        if (Network.isEthernet) {
            return 'ethernet-port';
        }
        if (!Network.hasInternet || Network.connectivity === "unknown") {
            return 'globe-x';
        }
    }
    Icon {
        size: 26
        anchors.centerIn: root
        source: Icons.url(root.network_icon)
        icon_color: {
            !Network.hasInternet ? Theme.danger : 'white';
        }
    }
}
