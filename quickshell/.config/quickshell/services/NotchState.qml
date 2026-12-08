pragma Singleton
import Quickshell

Singleton {
    enum Mode {
        Clock,
        Launcher,
        WallpaperPicker,
        SchemePicker
    }

    property int mode: NotchState.Mode.Clock

    onModeChanged: {
        console.log("mode ->", mode);
    }

    function setMode(next): void {
        mode = next;
    }

    function close(): void {
        mode = NotchState.Mode.Clock;
    }

    function toggle(next): void {
        mode = (mode === next) ? NotchState.Mode.Clock : next;
    }
}
