pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var audio: root.sink?.audio ?? null
    readonly property var micAudio: root.source?.audio ?? null

    readonly property var outputDevices: Pipewire.nodes.values.filter(n => !n.isStream && n.isSink)
    readonly property var inputDevices: Pipewire.nodes.values.filter(n => !n.isStream && !n.isSink && n.audio)

    property real displayed: 0.0
    property real commanded: 0.0
    property bool settling: false

    readonly property real volume: root.displayed
    readonly property int volumePercent: Math.round(root.volume * 100)
    readonly property bool isMuted: root.audio?.muted ?? false
    readonly property bool atMax: root.volume >= 0.999
    readonly property bool atMin: root.volume <= 0.001

    property real micDisplayed: 0.0
    property real micCommanded: 0.0
    property bool micSettling: false

    readonly property real micVolume: root.micDisplayed
    readonly property int micPercent: Math.round(root.micVolume * 100)
    readonly property bool micMuted: root.micAudio?.muted ?? false
    readonly property bool micAtMax: root.micVolume >= 0.999
    readonly property bool micAtMin: root.micVolume <= 0.001

    readonly property real step: 0.10
    readonly property real wheelStep: 0.05

    signal volumeUpdated
    signal micUpdated

    property bool ready: false
    property bool micReady: false

    Timer {
        id: readyTimer
        interval: 1200
        onTriggered: root.ready = true
    }

    Timer {
        id: micReadyTimer
        interval: 1200
        onTriggered: root.micReady = true
    }

    Timer {
        id: settleTimer
        interval: 500
        onTriggered: root.settling = false
    }

    Timer {
        id: micSettleTimer
        interval: 500
        onTriggered: root.micSettling = false
    }

    onAudioChanged: {
        root.ready = false;
        root.settling = false;
        settleTimer.stop();
        if (root.audio) {
            root.displayed = root.audio.volume;
            readyTimer.restart();
        }
    }

    onMicAudioChanged: {
        root.micReady = false;
        root.micSettling = false;
        micSettleTimer.stop();
        if (root.micAudio) {
            root.micDisplayed = root.micAudio.volume;
            micReadyTimer.restart();
        }
    }

    Component.onCompleted: {
        if (root.audio) {
            root.displayed = root.audio.volume;
            readyTimer.start();
        }
        if (root.micAudio) {
            root.micDisplayed = root.micAudio.volume;
            micReadyTimer.start();
        }
    }

    PwObjectTracker {
        objects: [root.sink, root.source].concat(root.outputDevices, root.inputDevices)
    }

    Connections {
        target: root.audio

        function onVolumeChanged() {
            const value = root.audio.volume;

            if (root.settling) {
                if (Math.abs(value - root.commanded) > 0.005)
                    return;
                root.settling = false;
                settleTimer.stop();
                root.displayed = value;
                return;
            }

            root.displayed = value;
            if (root.ready)
                root.volumeUpdated();
        }

        function onMutedChanged() {
            if (root.ready)
                root.volumeUpdated();
        }
    }

    Connections {
        target: root.micAudio

        function onVolumeChanged() {
            const value = root.micAudio.volume;

            if (root.micSettling) {
                if (Math.abs(value - root.micCommanded) > 0.005)
                    return;
                root.micSettling = false;
                micSettleTimer.stop();
                root.micDisplayed = value;
                return;
            }

            root.micDisplayed = value;
            if (root.micReady)
                root.micUpdated();
        }

        function onMutedChanged() {
            if (root.micReady)
                root.micUpdated();
        }
    }

    function setVolume(value: real): void {
        const next = Math.max(0.0, Math.min(1.0, value));
        root.displayed = next;
        root.commanded = next;
        root.settling = true;
        settleTimer.restart();
        if (root.audio && Math.abs(root.audio.volume - next) > 0.0001)
            root.audio.volume = next;
        root.volumeUpdated();
    }

    function setVolumePercent(percent: real): void {
        root.setVolume(percent / 100);
    }

    function changeVolume(delta: real): void {
        root.setVolume(root.volume + delta);
    }

    function volumeUp(): void {
        root.setVolume(root.volume + root.step);
    }

    function volumeDown(): void {
        root.setVolume(root.volume - root.step);
    }

    function toggleMute(): void {
        if (root.audio)
            root.audio.muted = !root.audio.muted;
        root.volumeUpdated();
    }

    function setMuted(muted: bool): void {
        if (root.audio)
            root.audio.muted = muted;
        root.volumeUpdated();
    }

    function setMicVolume(value: real): void {
        const next = Math.max(0.0, Math.min(1.0, value));
        root.micDisplayed = next;
        root.micCommanded = next;
        root.micSettling = true;
        micSettleTimer.restart();
        if (root.micAudio && Math.abs(root.micAudio.volume - next) > 0.0001)
            root.micAudio.volume = next;
        root.micUpdated();
    }

    function setMicPercent(percent: real): void {
        root.setMicVolume(percent / 100);
    }

    function changeMicVolume(delta: real): void {
        root.setMicVolume(root.micVolume + delta);
    }

    function micUp(): void {
        root.setMicVolume(root.micVolume + root.step);
    }

    function micDown(): void {
        root.setMicVolume(root.micVolume - root.step);
    }

    function toggleMicMute(): void {
        if (root.micAudio)
            root.micAudio.muted = !root.micAudio.muted;
        root.micUpdated();
    }

    function setMicMuted(muted: bool): void {
        if (root.micAudio)
            root.micAudio.muted = muted;
        root.micUpdated();
    }

    function deviceName(node): string {
        if (!node)
            return "";
        return node.nickname || node.description || node.name;
    }

    function isDefaultOutput(node): bool {
        return !!node && !!root.sink && node.id === root.sink.id;
    }

    function isDefaultInput(node): bool {
        return !!node && !!root.source && node.id === root.source.id;
    }

    function setOutputDevice(node): void {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setInputDevice(node): void {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }
}
