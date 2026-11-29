pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../notifications"

// Removable-drive plug/unplug notifications: `udevadm monitor` is only the
// trigger, `lsblk` is the source of truth (diffed against what was there
// before), so a burst of udev events for one drive just causes one rescan.
QtObject {
    id: root

    // path -> { label } for every removable filesystem seen so far. The
    // first scan only fills this in silently, so drives that were already
    // plugged in when the shell started don't each pop a notification
    property var known: ({})
    property bool primed: false

    readonly property string soundDir: "/usr/share/sounds/freedesktop/stereo/"
    readonly property int popupTimeout: 15000

    // singletons are lazy - shell.qml calls this once so the monitor starts
    function init() {
    }

    function playSound(name) {
        Quickshell.execDetached(["pw-play", root.soundDir + name + ".oga"]);
    }

    // mounts via udisks (lands in /run/media/<user>/<label>) unless the
    // device is already mounted, then opens the folder in yazi. The device
    // path is passed as $1, never spliced into the script text
    function mountAndOpen(device) {
        const script = 'dev="$1"; ' + 'mp=$(findmnt -n -o TARGET -S "$dev" | head -1); ' + 'if [ -z "$mp" ]; then ' + 'out=$(udisksctl mount -b "$dev" --no-user-interaction 2>&1) || { notify-send -u critical "Mount failed" "$out"; exit 1; }; ' + 'mp=$(findmnt -n -o TARGET -S "$dev" | head -1); ' + 'fi; ' + 'exec kitty yazi "$mp"';
        Quickshell.execDetached(["bash", "-c", script, "usb-mount", device]);
    }

    function handleScan(text) {
        let devices = [];
        try {
            devices = JSON.parse(text).blockdevices;
        } catch (e) {
            return;
        }

        // hotplug = USB drives and SD cards; fstype filters out bare disks,
        // empty card-reader slots and the partitioned parent of a drive
        const current = {};
        for (const d of devices) {
            if (!d.hotplug || !d.fstype || d.fstype === "swap")
                continue;
            current[d.path] = {
                label: d.label || d.path.replace("/dev/", "")
            };
        }

        if (root.primed) {
            // one sound per scan, however many partitions changed at once
            let added = false;
            let removed = false;
            for (const path in current) {
                if (!(path in root.known)) {
                    root.announceAdded(path, current[path].label);
                    added = true;
                }
            }
            for (const path in root.known) {
                if (!(path in current)) {
                    root.announceRemoved(root.known[path].label);
                    removed = true;
                }
            }
            if (added)
                root.playSound("device-added");
            if (removed)
                root.playSound("device-removed");
        }

        root.known = current;
        root.primed = true;
    }

    function announceAdded(path, label) {
        Notifications.notifyLocal("USB", "Drive connected", label, undefined, [
            {
                label: "Mount & open",
                run: () => root.mountAndOpen(path)
            }
        ], root.popupTimeout);
    }

    function announceRemoved(label) {
        Notifications.notifyLocal("USB", "Drive removed", label);
    }

    property Process monitorProcess: Process {
        running: true
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=block"]
        stdout: SplitParser {
            onRead: line => {
                if (/\s(add|remove)\s.*\(block\)/.test(line))
                    settleTimer.restart();
            }
        }
    }

    // udev emits several events per drive (disk + each partition) in quick
    // succession - wait for them to settle, then scan once
    property Timer settleTimer: Timer {
        interval: 600
        onTriggered: {
            if (!root.scanProcess.running)
                root.scanProcess.running = true;
        }
    }

    property Process scanProcess: Process {
        command: ["lsblk", "-J", "-o", "PATH,TYPE,HOTPLUG,FSTYPE,LABEL"]
        stdout: StdioCollector {
            onStreamFinished: root.handleScan(text)
        }
    }

    Component.onCompleted: root.scanProcess.running = true
}
