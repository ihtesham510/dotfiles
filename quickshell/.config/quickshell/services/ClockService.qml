pragma Singleton
import Quickshell

Singleton {
    id: root

    readonly property alias date: source.date

    SystemClock {
        id: source
        precision: SystemClock.Seconds
    }
}
