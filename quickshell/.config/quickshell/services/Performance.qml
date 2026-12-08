pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool active: true
    property int interval: 2000

    function refresh(): void {
        root.poll();
    }

    property bool batteryPresent: false
    property string batteryStatus: "Unknown"
    property int batteryPercent: 0
    property real batteryHealth: -1
    property real batteryTemperature: -1
    property real batteryDesignCapacity: -1
    property real batteryFullCapacity: -1
    property real batteryEnergy: -1
    property real batteryPower: -1
    property int batteryCycles: -1
    property real batteryTimeLeft: -1
    property real batteryLastCharged: 0
    property string batteryLastChargedText: "Unknown"

    readonly property bool batteryCharging: root.batteryStatus === "Charging"
    readonly property bool batteryDischarging: root.batteryStatus === "Discharging"
    readonly property bool batteryFull: root.batteryStatus === "Full"
    readonly property bool batteryPluggedIn: root.batteryPresent && root.batteryStatus !== "Discharging" && root.batteryStatus !== "Unknown"
    readonly property bool batteryHasTemperature: root.batteryTemperature >= 0
    readonly property string batteryTimeLeftText: root.formatDuration(root.batteryTimeLeft)

    property string gpuVendor: ""
    readonly property bool gpuAvailable: root.gpuVendor !== ""

    property real gpuTemperature: -1
    property real gpuUsage: -1
    property real gpuMemoryUsed: -1
    property real gpuMemoryTotal: -1
    property real gpuClock: -1
    property real gpuPower: -1
    property real gpuFanRpm: -1
    property real gpuFanPercent: -1

    readonly property int gpuUsagePercent: root.gpuUsage < 0 ? -1 : Math.round(root.gpuUsage * 100)
    readonly property real gpuMemoryPercent: root.gpuMemoryTotal > 0 && root.gpuMemoryUsed >= 0 ? root.gpuMemoryUsed / root.gpuMemoryTotal * 100 : -1

    property real cpuTemperature: -1
    property real cpuUsage: 0.0
    property real cpuLoad1: 0.0
    property real cpuLoad5: 0.0
    property real cpuLoad15: 0.0
    property var cpuCoreLoads: []

    readonly property int cpuUsagePercent: Math.round(root.cpuUsage * 100)
    readonly property int cpuCoreCount: root.cpuCoreLoads.length
    readonly property bool cpuHasTemperature: root.cpuTemperature >= 0

    property real memTotal: 0
    property real memUsed: 0
    readonly property real memAvailable: Math.max(0, root.memTotal - root.memUsed)
    readonly property real memUsedPercent: root.memTotal > 0 ? root.memUsed / root.memTotal * 100 : 0

    function formatBytes(bytes: real): string {
        if (bytes < 0)
            return "--";
        const gib = bytes / (1024 * 1024 * 1024);
        if (gib >= 1)
            return gib.toFixed(1) + " GiB";
        return Math.round(bytes / (1024 * 1024)) + " MiB";
    }

    function formatDuration(seconds: real): string {
        if (seconds < 0)
            return "--";
        let h = Math.floor(seconds / 3600);
        let m = Math.round((seconds % 3600) / 60);
        if (m === 60) {
            h += 1;
            m = 0;
        }
        return h > 0 ? h + "h " + m + "m" : m + "m";
    }

    function formatAgo(ms: real): string {
        if (ms <= 0)
            return "Unknown";
        const s = Math.max(0, (Date.now() - ms) / 1000);
        if (s < 60)
            return "Just now";
        if (s < 3600)
            return Math.floor(s / 60) + " min ago";
        if (s < 86400)
            return Math.floor(s / 3600) + " h ago";
        return Math.floor(s / 86400) + " d ago";
    }

    function num(s: string): real {
        const v = parseFloat(s);
        return isNaN(v) ? -1 : v;
    }

    component Sysfs: FileView {
        blockLoading: true
        printErrors: false

        function read(): string {
            if (path === "")
                return "";
            reload();
            return text().trim();
        }
    }

    property bool discovered: false
    property string bat: ""
    property string batFiles: ""
    property string cpuTempPath: ""
    property bool hasNvidia: false
    property string amdDev: ""
    property string amdDevFiles: ""
    property string amdHw: ""
    property string amdHwFiles: ""

    function has(files: string, name: string): bool {
        return files.indexOf(" " + name + " ") >= 0;
    }

    function batPath(name: string): string {
        return root.bat !== "" && root.has(root.batFiles, name) ? root.bat + "/" + name : "";
    }

    function amdDevPath(name: string): string {
        return root.amdDev !== "" && root.has(root.amdDevFiles, name) ? root.amdDev + "/" + name : "";
    }

    function amdHwPath(name: string): string {
        return root.amdHw !== "" && root.has(root.amdHwFiles, name) ? root.amdHw + "/" + name : "";
    }

    readonly property string discoveryScript: `
        mkdir -p "$(dirname "$1")"

        for d in /sys/class/power_supply/*; do
            [ "$(cat "$d/type" 2>/dev/null)" = Battery ] || continue
            [ "$(cat "$d/scope" 2>/dev/null)" = Device ] && continue
            echo "bat=$d"
            echo "batfiles=$(ls "$d" | xargs)"
            break
        done

        cpu=""
        for h in /sys/class/hwmon/hwmon*; do
            case "$(cat "$h/name" 2>/dev/null)" in
                k10temp|coretemp|zenpower|cpu_thermal) cpu="$h/temp1_input"; break;;
            esac
        done
        if [ -z "$cpu" ]; then
            for z in /sys/class/thermal/thermal_zone*; do
                if [ "$(cat "$z/type" 2>/dev/null)" = x86_pkg_temp ]; then cpu="$z/temp"; break; fi
            done
        fi
        [ -n "$cpu" ] && echo "cputemp=$cpu"

        if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
            echo "nvidia=1"
        fi

        best=""; bestmem=-1
        for c in /sys/class/drm/card[0-9]; do
            d="$c/device"
            [ "$(cat "$d/vendor" 2>/dev/null)" = 0x1002 ] || continue
            m=$(cat "$d/mem_info_vram_total" 2>/dev/null || echo 0)
            if [ "$m" -gt "$bestmem" ]; then best="$d"; bestmem="$m"; fi
        done
        if [ -n "$best" ]; then
            echo "amddev=$best"
            echo "amddevfiles=$(ls "$best" | xargs)"
            hw=$(ls -d "$best"/hwmon/hwmon* 2>/dev/null | head -n 1)
            if [ -n "$hw" ]; then
                echo "amdhw=$hw"
                echo "amdhwfiles=$(ls "$hw" | xargs)"
            fi
        fi
    `

    function parseDiscovery(output: string): void {
        for (const line of output.split("\n")) {
            const i = line.indexOf("=");
            if (i < 0)
                continue;
            const key = line.substring(0, i);
            const value = line.substring(i + 1).trim();

            switch (key) {
            case "bat":
                root.bat = value;
                break;
            case "batfiles":
                root.batFiles = " " + value + " ";
                break;
            case "cputemp":
                root.cpuTempPath = value;
                break;
            case "nvidia":
                root.hasNvidia = true;
                break;
            case "amddev":
                root.amdDev = value;
                break;
            case "amddevfiles":
                root.amdDevFiles = " " + value + " ";
                break;
            case "amdhw":
                root.amdHw = value;
                break;
            case "amdhwfiles":
                root.amdHwFiles = " " + value + " ";
                break;
            }
        }

        if (root.hasNvidia)
            root.gpuVendor = "nvidia";
        else if (root.amdDev !== "")
            root.gpuVendor = "amd";

        const saved = parseFloat(lastChargedFile.read());
        if (saved > 0) {
            root.batteryLastCharged = saved;
            root.batteryLastChargedText = root.formatAgo(saved);
        }

        root.discovered = true;
    }

    Process {
        id: discovery
        running: true
        command: ["sh", "-c", root.discoveryScript, "sh", lastChargedFile.path]
        stdout: StdioCollector {
            onStreamFinished: root.parseDiscovery(text)
        }
    }

    Timer {
        interval: root.interval
        repeat: true
        running: root.active && root.discovered
        triggeredOnStart: true
        onTriggered: root.poll()
    }

    function poll(): void {
        root.pollCpu();
        root.pollMemory();
        root.pollBattery();
        root.pollGpu();
    }

    Sysfs {
        id: fStat
        path: "/proc/stat"
    }
    Sysfs {
        id: fLoadavg
        path: "/proc/loadavg"
    }
    Sysfs {
        id: fCpuTemp
        path: root.cpuTempPath
    }

    property var cpuPrevious: ({})

    function pollCpu(): void {
        const previous = root.cpuPrevious;
        const current = {};
        const cores = [];
        let total = 0.0;

        for (const line of fStat.read().split("\n")) {
            if (!line.startsWith("cpu"))
                continue;

            const parts = line.trim().split(/\s+/);
            const name = parts[0];
            const values = parts.slice(1, 9).map(Number);
            const idle = values[3] + (values[4] || 0);
            const sum = values.reduce((a, b) => a + b, 0);
            current[name] = {
                idle: idle,
                sum: sum
            };

            let usage = 0.0;
            const before = previous[name];
            if (before && sum > before.sum)
                usage = 1.0 - (idle - before.idle) / (sum - before.sum);
            usage = Math.max(0.0, Math.min(1.0, usage));

            if (name === "cpu")
                total = usage;
            else
                cores.push(usage);
        }

        root.cpuPrevious = current;
        root.cpuUsage = total;
        root.cpuCoreLoads = cores;

        const load = fLoadavg.read().split(" ");
        root.cpuLoad1 = parseFloat(load[0]) || 0;
        root.cpuLoad5 = parseFloat(load[1]) || 0;
        root.cpuLoad15 = parseFloat(load[2]) || 0;

        const temp = root.num(fCpuTemp.read());
        root.cpuTemperature = temp >= 0 ? temp / 1000 : -1;
    }

    Sysfs {
        id: fMeminfo
        path: "/proc/meminfo"
    }

    function pollMemory(): void {
        const info = {};
        for (const line of fMeminfo.read().split("\n")) {
            const m = line.match(/^(\w+):\s+(\d+)/);
            if (m)
                info[m[1]] = parseInt(m[2]) * 1024;
        }

        const total = info.MemTotal ?? 0;
        const available = info.MemAvailable ?? ((info.MemFree ?? 0) + (info.Buffers ?? 0) + (info.Cached ?? 0));
        root.memTotal = total;
        root.memUsed = Math.max(0, total - available);
    }

    Sysfs {
        id: bCapacity
        path: root.batPath("capacity")
    }
    Sysfs {
        id: bStatus
        path: root.batPath("status")
    }
    Sysfs {
        id: bTemp
        path: root.batPath("temp")
    }
    Sysfs {
        id: bCycles
        path: root.batPath("cycle_count")
    }
    Sysfs {
        id: bVoltageNow
        path: root.batPath("voltage_now")
    }
    Sysfs {
        id: bVoltageMin
        path: root.batPath("voltage_min_design")
    }
    Sysfs {
        id: bEnergyFull
        path: root.batPath("energy_full")
    }
    Sysfs {
        id: bEnergyDesign
        path: root.batPath("energy_full_design")
    }
    Sysfs {
        id: bEnergyNow
        path: root.batPath("energy_now")
    }
    Sysfs {
        id: bPowerNow
        path: root.batPath("power_now")
    }
    Sysfs {
        id: bChargeFull
        path: root.batPath("charge_full")
    }
    Sysfs {
        id: bChargeDesign
        path: root.batPath("charge_full_design")
    }
    Sysfs {
        id: bChargeNow
        path: root.batPath("charge_now")
    }
    Sysfs {
        id: bCurrentNow
        path: root.batPath("current_now")
    }

    Sysfs {
        id: lastChargedFile
        path: Quickshell.statePath("battery-last-charged")
    }

    property string batteryPreviousStatus: ""
    property real batteryPowerAverage: -1

    function stampLastCharged(): void {
        root.batteryLastCharged = Date.now();
        lastChargedFile.setText(String(Math.round(root.batteryLastCharged)));
    }

    function trackLastCharged(status: string): void {
        const previous = root.batteryPreviousStatus;
        root.batteryPreviousStatus = status;

        if (previous === "") {
            if (root.batteryLastCharged === 0 && (status === "Full" || status === "Charging"))
                root.stampLastCharged();
            return;
        }
        if (status === previous)
            return;
        if (status === "Full" || (previous === "Charging" && status !== "Charging"))
            root.stampLastCharged();
    }

    function pollBattery(): void {
        if (root.bat === "") {
            root.batteryPresent = false;
            return;
        }
        root.batteryPresent = true;

        const status = bStatus.read() || "Unknown";
        root.batteryStatus = status;
        root.batteryPercent = Math.max(0, Math.round(root.num(bCapacity.read())));

        let full, design, now, power;
        if (root.has(root.batFiles, "energy_full")) {
            full = root.num(bEnergyFull.read());
            design = root.num(bEnergyDesign.read());
            now = root.num(bEnergyNow.read());
            power = root.num(bPowerNow.read());
        } else {
            const vMin = root.num(bVoltageMin.read());
            const vNow = root.num(bVoltageNow.read());
            const vRef = vMin > 0 ? vMin : vNow;
            const toEnergy = a => a >= 0 && vRef > 0 ? a * vRef / 1e6 : -1;
            full = toEnergy(root.num(bChargeFull.read()));
            design = toEnergy(root.num(bChargeDesign.read()));
            now = toEnergy(root.num(bChargeNow.read()));

            const current = Math.abs(parseFloat(bCurrentNow.read()));
            power = !isNaN(current) && vNow > 0 ? current * vNow / 1e6 : -1;
        }

        root.batteryFullCapacity = full >= 0 ? full / 1e6 : -1;
        root.batteryDesignCapacity = design >= 0 ? design / 1e6 : -1;
        root.batteryEnergy = now >= 0 ? now / 1e6 : -1;
        root.batteryHealth = design > 0 && full >= 0 ? full / design * 100 : -1;

        if (power > 0) {
            const sameState = status === root.batteryPreviousStatus;
            root.batteryPowerAverage = root.batteryPowerAverage > 0 && sameState ? root.batteryPowerAverage * 0.8 + power * 0.2 : power;
        } else {
            root.batteryPowerAverage = -1;
        }
        const avg = root.batteryPowerAverage;
        root.batteryPower = avg > 0 ? avg / 1e6 : -1;

        let seconds = -1;
        if (avg > 0 && now >= 0) {
            if (status === "Discharging")
                seconds = now / avg * 3600;
            else if (status === "Charging" && full >= 0)
                seconds = Math.max(0, full - now) / avg * 3600;
        }
        root.batteryTimeLeft = seconds;

        const temp = root.num(bTemp.read());
        root.batteryTemperature = temp >= 0 ? temp / 10 : -1;
        root.batteryCycles = Math.round(root.num(bCycles.read()));

        root.trackLastCharged(status);
        root.batteryLastChargedText = root.batteryCharging ? "Charging now" : root.formatAgo(root.batteryLastCharged);
    }

    function pollGpu(): void {
        if (root.gpuVendor === "nvidia") {
            if (!nvidiaProcess.running)
                nvidiaProcess.running = true;
        } else if (root.gpuVendor === "amd") {
            root.pollAmd();
        }
    }

    Process {
        id: nvidiaProcess
        command: ["nvidia-smi", "--query-gpu=temperature.gpu,memory.used,memory.total,utilization.gpu,fan.speed,clocks.gr,power.draw", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const first = text.trim().split("\n")[0];
                if (!first)
                    return;
                const f = first.split(",").map(s => root.num(s.trim()));

                root.gpuTemperature = f[0];
                root.gpuMemoryUsed = f[1] >= 0 ? f[1] * 1024 * 1024 : -1;
                root.gpuMemoryTotal = f[2] >= 0 ? f[2] * 1024 * 1024 : -1;
                root.gpuUsage = f[3] >= 0 ? f[3] / 100 : -1;
                root.gpuFanPercent = f[4];
                root.gpuFanRpm = -1;
                root.gpuClock = f[5];
                root.gpuPower = f[6];
            }
        }
    }

    Sysfs {
        id: aBusy
        path: root.amdDevPath("gpu_busy_percent")
    }
    Sysfs {
        id: aVramUsed
        path: root.amdDevPath("mem_info_vram_used")
    }
    Sysfs {
        id: aVramTotal
        path: root.amdDevPath("mem_info_vram_total")
    }
    Sysfs {
        id: aSclk
        path: root.amdDevPath("pp_dpm_sclk")
    }
    Sysfs {
        id: aTemp
        path: root.amdHwPath("temp1_input")
    }
    Sysfs {
        id: aFan
        path: root.amdHwPath("fan1_input")
    }
    Sysfs {
        id: aPwm
        path: root.amdHwPath("pwm1")
    }
    Sysfs {
        id: aFreq
        path: root.amdHwPath("freq1_input")
    }
    Sysfs {
        id: aPowerAverage
        path: root.amdHwPath("power1_average")
    }
    Sysfs {
        id: aPowerInput
        path: root.amdHwPath("power1_input")
    }

    function pollAmd(): void {
        const busy = root.num(aBusy.read());
        root.gpuUsage = busy >= 0 ? busy / 100 : -1;

        const used = root.num(aVramUsed.read());
        const total = root.num(aVramTotal.read());
        root.gpuMemoryUsed = used;
        root.gpuMemoryTotal = total;

        const temp = root.num(aTemp.read());
        root.gpuTemperature = temp >= 0 ? temp / 1000 : -1;

        root.gpuFanRpm = root.num(aFan.read());
        const pwm = root.num(aPwm.read());
        root.gpuFanPercent = pwm >= 0 ? pwm / 255 * 100 : -1;

        const hz = root.num(aFreq.read());
        if (hz >= 0) {
            root.gpuClock = hz / 1e6;
        } else {
            const m = aSclk.read().match(/(\d+)\s*Mhz\s*\*/i);
            root.gpuClock = m ? parseInt(m[1]) : -1;
        }

        let power = root.num(aPowerAverage.read());
        if (power < 0)
            power = root.num(aPowerInput.read());
        root.gpuPower = power >= 0 ? power / 1e6 : -1;
    }
}
