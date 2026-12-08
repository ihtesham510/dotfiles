pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel
import qs.services

Singleton {
    id: root

    readonly property string directory: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property string defaultWallpaper: root.directory + "/anime girl.jpg"
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell"
    readonly property string schemeFile: root.cacheDir + "/scheme"
    readonly property string applyScript: Quickshell.env("HOME") + "/.config/matugen/apply.sh"

    property string current: root.defaultWallpaper
    property int syncTries: 0

    readonly property int currentIndex: {
        files.count;
        return root.indexOf(root.all());
    }

    Component.onCompleted: root.sync()

    // ask awww what is actually on screen
    Process {
        id: query
        command: ["sh", "-c", "awww query | grep -oP 'image: \\K.*' | head -n1"]

        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0) {
                    root.current = path;
                } else if (++root.syncTries < 10) {
                    retry.start();
                }
            }
        }
    }

    Timer {
        id: retry
        interval: 500
        onTriggered: {
            query.running = false;
            query.running = true;
        }
    }

    function sync(): void {
        root.syncTries = 0;
        retry.stop();
        query.running = false;
        query.running = true;
    }

    Process {
        id: colours
        command: ["sh", "-c", "mkdir -p \"$1\"; command -v matugen >/dev/null 2>&1 || exit 0; scheme=$(cat \"$3\" 2>/dev/null); [ -n \"$scheme\" ] || scheme=scheme-tonal-spot; sh \"$4\" \"$2\" \"$scheme\" >/dev/null 2>&1 || exit 1; " + "command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1", "sh", root.cacheDir, root.current, root.schemeFile, root.applyScript]

        onExited: Colours.refresh()
    }

    function applyColours(): void {
        if (root.current.length === 0)
            return;
        colours.running = false;
        colours.running = true;
    }

    FolderListModel {
        id: files

        folder: "file://" + root.directory
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif"]
        showDirs: false
        sortField: FolderListModel.Name
        sortCaseSensitive: false
    }

    function all(): var {
        const out = [];
        for (let i = 0; i < files.count; i++)
            out.push({
                name: files.get(i, "fileName"),
                path: files.get(i, "filePath")
            });
        return out;
    }
    function rabinKarp(text: string, pattern: string): bool {
        const n = text.length;
        const m = pattern.length;

        if (m === 0)
            return true;
        if (m > n)
            return false;

        const d = 256;   // Base for character set
        const q = 101;   // Prime modulus to keep hash values small
        let h = 1;       // Multiplier: d^(m-1) % q
        let pHash = 0;   // Pattern hash
        let tHash = 0;   // Current text window hash

        // Precompute h = Math.pow(d, m - 1) % q
        for (let i = 0; i < m - 1; i++) {
            h = (h * d) % q;
        }

        // Calculate initial hash values for pattern and first window
        for (let i = 0; i < m; i++) {
            pHash = (d * pHash + pattern.charCodeAt(i)) % q;
            tHash = (d * tHash + text.charCodeAt(i)) % q;
        }

        // Slide the pattern over text one character at a time
        for (let i = 0; i <= n - m; i++) {
            // If hashes match, verify characters to rule out spurious hits
            if (pHash === tHash) {
                let match = true;
                for (let j = 0; j < m; j++) {
                    if (text.charCodeAt(i + j) !== pattern.charCodeAt(j)) {
                        match = false;
                        break;
                    }
                }
                if (match)
                    return true;
            }

            // Compute rolling hash for the next window
            if (i < n - m) {
                tHash = (d * (tHash - text.charCodeAt(i) * h) + text.charCodeAt(i + m)) % q;

                // Handle negative modulo results in JavaScript/QML
                if (tHash < 0) {
                    tHash += q;
                }
            }
        }

        return false;
    }

    function search(query: string): var {
        const list = root.all();
        const q = query.trim().toLowerCase();
        if (q.length === 0)
            return list;
        return list.filter(w => rabinKarp(w.name.toLowerCase(), q));
    }

    function indexOf(list: var): int {
        return list.findIndex(w => w.path === root.current);
    }

    function setCurrent(path: string): void {
        if (path.length === 0 || path === root.current)
            return;
        root.current = path;
        root.applyColours();
    }
}
