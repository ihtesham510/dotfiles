pragma Singleton
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root
    readonly property var bat: UPower.displayDevice
    readonly property bool charging: bat.state === UPowerDeviceState.charging || bat.state === UPowerDeviceState.PendingCharge
    readonly property bool hasBattery: UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent
    readonly property int percentage: Math.round(bat.percentage * 100)
}
