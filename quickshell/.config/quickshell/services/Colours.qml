pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell"
    readonly property string file: root.cacheDir + "/colors.json"

    property var roles: ({})

    readonly property bool active: Object.keys(root.roles).length > 0

    function role(name: string, fallback: color): color {
        const value = root.roles[name];
        return value === undefined ? fallback : value;
    }

    function refresh(): void {
        reader.running = false;
        reader.running = true;
    }

    Process {
        id: reader
        command: ["cat", root.file]
        running: true

        stderr: StdioCollector {}

        stdout: StdioCollector {
            onStreamFinished: root.roles = root.parse(text)
        }
    }

    FileView {
        path: root.file
        watchChanges: true
        printErrors: false
        onFileChanged: root.refresh()
    }

    function parse(text: string): var {
        try {
            const parsed = JSON.parse(text);
            return parsed && typeof parsed === "object" ? parsed : ({});
        } catch (e) {
            return ({});
        }
    }
}
