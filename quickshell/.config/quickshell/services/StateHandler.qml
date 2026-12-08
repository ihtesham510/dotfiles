import Quickshell.Io
import QtQuick
import qs.services

Item {
    id: root
    readonly property bool launcherOpen: NotchState.mode === NotchState.Mode.Launcher
    readonly property bool wallpaperPickerOpen: NotchState.mode === NotchState.Mode.WallpaperPicker
    readonly property bool schemePickerOpen: NotchState.mode === NotchState.Mode.SchemePicker

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            if (root.launcherOpen) {
                NotchState.setMode(NotchState.Mode.Clock);
            } else {
                NotchState.setMode(NotchState.Mode.Launcher);
            }
        }
        function open(): void {
            NotchState.setMode(NotchState.Mode.Launcher);
        }
        function close(): void {
            NotchState.setMode(NotchState.Mode.Clock);
        }
        function isOpen(): bool {
            return root.launcherOpen;
        }
    }

    IpcHandler {
        target: "wallpaper_picker"

        function toggle(): void {
            if (root.wallpaperPickerOpen) {
                NotchState.setMode(NotchState.Mode.Clock);
            } else {
                NotchState.setMode(NotchState.Mode.WallpaperPicker);
            }
        }
        function open(): void {
            NotchState.setMode(NotchState.Mode.WallpaperPicker);
        }
        function close(): void {
            NotchState.close();
        }
        function isOpen(): bool {
            return root.wallpaperPickerOpen;
        }
    }
    IpcHandler {
        target: "scheme_picker"

        function toggle(): void {
            if (root.schemePickerOpen) {
                NotchState.setMode(NotchState.Mode.Clock);
            } else {
                NotchState.setMode(NotchState.Mode.SchemePicker);
            }
        }
        function open(): void {
            NotchState.setMode(NotchState.Mode.SchemePicker);
        }
        function close(): void {
            NotchState.close();
        }
        function isOpen(): bool {
            return root.schemePickerOpen;
        }
    }
}
