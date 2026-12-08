pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Singleton {
    id: root

    property bool active: true

    property string label: "Offline"
    property string networkName: "no-network"
    property string interfaceName: ""
    property int signalStrength: 0
    property string connectivity: "unknown"
    property var activeInterfaces: []

    readonly property bool online: root.label !== "Offline"
    readonly property bool isEthernet: root.label === "Ethernet"
    readonly property bool isWifi: root.label === "Wi-Fi"
    readonly property bool hasInternet: root.connectivity === "full" || (root.connectivity === "unknown" && root.online)

    function refresh(): void {
        if (!statusProbe.running)
            statusProbe.running = true;
    }

    function refreshSignal(): void {
        if (!signalProbe.running)
            signalProbe.running = true;
    }

    function refreshConnectivity(): void {
        if (!connectivityProbe.running)
            connectivityProbe.running = true;
    }

    function cLocaleEnvironment(): var {
        return {
            LC_ALL: "C"
        };
    }

    // split(":") gets wrong for names like "Cafe: Guest".
    function splitTerse(line: string): var {
        const fields = [];
        let current = "";
        for (let i = 0; i < line.length; i++) {
            const c = line[i];
            if (c === "\\" && i + 1 < line.length) {
                current += line[++i];
            } else if (c === ":") {
                fields.push(current);
                current = "";
            } else {
                current += c;
            }
        }
        fields.push(current);
        return fields;
    }

    Process {
        id: statusProbe
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
        environment: root.cLocaleEnvironment()

        stdout: StdioCollector {
            onStreamFinished: root.applyStatus(text)
        }
    }

    function applyStatus(output: string): void {
        let wifi = null;
        let ethernet = null;
        const interfaces = [];

        for (const line of output.split("\n")) {
            if (line === "")
                continue;
            const [device, type, state, connection] = root.splitTerse(line);
            if (!state || !state.startsWith("connected"))
                continue;

            if (type === "wifi") {
                interfaces.push(device);
                if (!wifi)
                    wifi = {
                        device,
                        connection
                    };
            } else if (type === "ethernet") {
                interfaces.push(device);
                if (!ethernet)
                    ethernet = {
                        device,
                        connection
                    };
            }
        }

        if (interfaces.join(",") !== root.activeInterfaces.join(","))
            root.activeInterfaces = interfaces;

        const primary = ethernet ?? wifi;
        root.interfaceName = primary ? primary.device : "";
        root.label = ethernet ? "Ethernet" : wifi ? "Wi-Fi" : "Offline";

        if (ethernet) {
            root.networkName = ethernet.connection;
            root.signalStrength = 0;
        } else if (wifi) {
            root.networkName = wifi.connection;
            root.refreshSignal();
        } else {
            root.networkName = "no-network";
            root.signalStrength = 0;
        }

        if (primary)
            root.refreshConnectivity();
        else
            root.connectivity = "none";
    }

    Process {
        id: signalProbe
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SSID", "device", "wifi", "list", "--rescan", "no"]
        environment: root.cLocaleEnvironment()

        stdout: StdioCollector {
            onStreamFinished: root.applySignal(text)
        }
    }

    function applySignal(output: string): void {
        for (const line of output.split("\n")) {
            const [inUse, signal, ssid] = root.splitTerse(line);
            if (inUse !== "*")
                continue;
            const value = parseInt(signal);
            root.signalStrength = isNaN(value) ? 0 : value;
            if (ssid)
                root.networkName = ssid;
            return;
        }
        root.signalStrength = 0;
    }

    Process {
        id: connectivityProbe
        command: ["nmcli", "-t", "networking", "connectivity", "check"]
        environment: root.cLocaleEnvironment()

        stdout: StdioCollector {
            onStreamFinished: root.connectivity = text.trim() || "unknown"
        }
    }

    Process {
        id: monitor
        running: true
        command: ["nmcli", "monitor"]
        environment: root.cLocaleEnvironment()

        stdout: SplitParser {
            onRead: eventDebounce.restart()
        }

        onExited: monitorRestart.start()
    }

    Timer {
        id: eventDebounce
        interval: 400
        onTriggered: root.refresh()
    }

    Timer {
        id: monitorRestart
        interval: 5000
        onTriggered: monitor.running = true
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: 5000
        running: root.isWifi
        repeat: true
        onTriggered: root.refreshSignal()
    }

    Timer {
        interval: 20000
        running: root.online
        repeat: true
        onTriggered: root.refreshConnectivity()
    }

    property real downloadSpeed: 0
    property real uploadSpeed: 0

    property real totalReceived: 0
    property real totalSent: 0

    readonly property real downloadBitrate: root.downloadSpeed * 8
    readonly property real uploadBitrate: root.uploadSpeed * 8

    readonly property string downloadSpeedText: root.formatSpeed(root.downloadSpeed)
    readonly property string uploadSpeedText: root.formatSpeed(root.uploadSpeed)
    readonly property string downloadBitrateText: root.formatBitrate(root.downloadBitrate)
    readonly property string uploadBitrateText: root.formatBitrate(root.uploadBitrate)

    function formatSpeed(bytesPerSecond: real): string {
        const units = ["B/s", "KB/s", "MB/s", "GB/s"];
        let value = Math.max(0, bytesPerSecond);
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        const digits = unit === 0 ? 0 : value >= 100 ? 0 : 1;
        return value.toFixed(digits) + " " + units[unit];
    }

    function formatBitrate(bitsPerSecond: real): string {
        const units = ["bps", "Kbps", "Mbps", "Gbps"];
        let value = Math.max(0, bitsPerSecond);
        let unit = 0;
        while (value >= 1000 && unit < units.length - 1) {
            value /= 1000;
            unit++;
        }
        const digits = unit === 0 ? 0 : value >= 100 ? 0 : 1;
        return value.toFixed(digits) + " " + units[unit];
    }

    function formatBytes(bytes: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let value = Math.max(0, bytes);
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        const digits = unit === 0 ? 0 : value >= 100 ? 0 : 1;
        return value.toFixed(digits) + " " + units[unit];
    }

    FileView {
        id: netDev
        path: "/proc/net/dev"
        blockLoading: true
        printErrors: false
    }

    property var usageCounters: ({})
    property real usageSampleTime: 0

    function pollUsage(): void {
        const now = Date.now();
        const wanted = root.activeInterfaces;
        const current = {};
        let received = 0;
        let sent = 0;

        netDev.reload();
        const lines = netDev.text().split("\n");
        for (let i = 2; i < lines.length; i++) {
            const line = lines[i];
            const colon = line.indexOf(":");
            if (colon < 0)
                continue;
            const name = line.slice(0, colon).trim();
            if (wanted.indexOf(name) < 0)
                continue;

            const fields = line.slice(colon + 1).trim().split(/\s+/);
            const rx = Number(fields[0]);
            const tx = Number(fields[8]);
            current[name] = {
                rx,
                tx
            };
            received += rx;
            sent += tx;
        }

        const seconds = (now - root.usageSampleTime) / 1000;
        if (root.usageSampleTime > 0 && seconds > 0) {
            let downloaded = 0;
            let uploaded = 0;
            for (const name in current) {
                const before = root.usageCounters[name];
                if (!before)
                    continue;
                downloaded += Math.max(0, current[name].rx - before.rx);
                uploaded += Math.max(0, current[name].tx - before.tx);
            }
            root.downloadSpeed = downloaded / seconds;
            root.uploadSpeed = uploaded / seconds;
        } else {
            root.downloadSpeed = 0;
            root.uploadSpeed = 0;
        }

        root.usageCounters = current;
        root.usageSampleTime = now;
        root.totalReceived = received;
        root.totalSent = sent;
    }

    onActiveChanged: {
        if (!root.active) {
            root.downloadSpeed = 0;
            root.uploadSpeed = 0;
            root.usageSampleTime = 0;
        }
    }

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pollUsage()
    }

    // qmllint disable unresolved-type
    readonly property var btAdapter: Bluetooth.defaultAdapter
    // qmllint enable unresolved-type

    readonly property bool bluetoothAvailable: root.btAdapter !== null
    readonly property bool bluetoothEnabled: root.btAdapter?.enabled ?? false
    readonly property bool bluetoothScanning: root.btAdapter?.discovering ?? false

    readonly property var bluetoothDevices: root.btAdapter ? root.btAdapter.devices.values : []
    readonly property var pairedDevices: root.bluetoothDevices.filter(d => d.paired)
    readonly property var connectedDevices: root.bluetoothDevices.filter(d => d.connected)
    readonly property var availableDevices: root.bluetoothDevices.filter(d => !d.paired)

    readonly property var batteryDevices: root.connectedDevices.filter(d => d.batteryAvailable)
    readonly property bool hasBluetoothBattery: root.batteryDevices.length > 0
    readonly property int bluetoothBatteryPercent: root.hasBluetoothBattery ? root.deviceBatteryPercent(root.batteryDevices[0]) : -1
    readonly property bool bluetoothConnected: root.connectedDevices.length > 0
    readonly property string bluetoothDeviceName: root.bluetoothConnected ? root.deviceName(root.connectedDevices[0]) : ""

    function deviceName(device): string {
        if (!device)
            return "";
        return device.name || device.deviceName || device.address;
    }

    function deviceBatteryPercent(device): int {
        if (!device || !device.batteryAvailable)
            return -1;
        return Math.round(device.battery * 100);
    }

    function setBluetoothEnabled(enabled: bool): void {
        if (root.btAdapter)
            root.btAdapter.enabled = enabled;
    }

    function toggleBluetooth(): void {
        root.setBluetoothEnabled(!root.bluetoothEnabled);
    }

    property int scanDuration: 30000

    function startScan(): void {
        if (!root.btAdapter || !root.btAdapter.enabled)
            return;
        root.btAdapter.discovering = true;
        scanTimer.restart();
    }

    function stopScan(): void {
        scanTimer.stop();
        if (root.btAdapter)
            root.btAdapter.discovering = false;
    }

    function toggleScan(): void {
        if (root.bluetoothScanning)
            root.stopScan();
        else
            root.startScan();
    }

    Timer {
        id: scanTimer
        interval: root.scanDuration
        onTriggered: root.stopScan()
    }

    function connectDevice(device): void {
        if (device && !device.connected)
            device.connect();
    }

    function disconnectDevice(device): void {
        if (device && device.connected)
            device.disconnect();
    }

    function toggleDevice(device): void {
        if (!device)
            return;
        if (device.connected)
            device.disconnect();
        else
            device.connect();
    }

    property var pairingDevice: null

    function pairDevice(device): void {
        if (!device || device.paired)
            return;
        root.pairingDevice = device;
        pairTimeout.restart();
        device.trusted = true;
        device.pair();
    }

    function cancelPairing(): void {
        if (root.pairingDevice)
            root.pairingDevice.cancelPair();
        root.pairingDevice = null;
        pairTimeout.stop();
    }

    function forgetDevice(device): void {
        if (device)
            device.forget();
    }

    Connections {
        target: root.pairingDevice
        enabled: root.pairingDevice !== null

        function onPairedChanged() {
            const device = root.pairingDevice;
            if (device && device.paired) {
                root.pairingDevice = null;
                pairTimeout.stop();
                device.connect();
            }
        }
    }

    Timer {
        id: pairTimeout
        interval: 45000
        onTriggered: root.cancelPairing()
    }
}
