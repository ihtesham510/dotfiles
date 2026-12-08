pragma Singleton
import Quickshell

Singleton {
    enum Mode {
        Idle
    }

    property int mode: ControlPanelState.Mode.Idle

    onModeChanged: {
        console.log("mode ->", mode);
    }

    function setMode(next): void {
        mode = next;
    }

    function close(): void {
        mode = ControlPanelState.Mode.Idle;
    }

    function toggle(next): void {
        mode = (mode === next) ? ControlPanelState.Mode.Idle : next;
    }
}
