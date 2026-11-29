import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../shared"

PanelWindow {
    id: popupWindow

    // preferred monitor order, skipping past any that currently have a
    // fullscreen client - a layer-shell surface can end up rendered *under*
    // a fullscreen window while still being an interactive region, which is
    // both invisible (can't see the notification) and can steal pointer
    // input from the fullscreen app; picking a monitor with nothing
    // fullscreen avoids both
    readonly property var monitorOrder: ["DP-1", "DP-2", "HDMI-A-1"]

    // some games grab/capture the pointer for mouselook even when run
    // windowed (not Hyprland-fullscreen) - Minecraft is the known case, via
    // Prism. Hyprland's hasFullscreen check above doesn't catch these since
    // they're genuinely just a normal window, so the same layer-shell
    // click-stealing bug the comment above describes still happens. Matched
    // by window class/title (same lastIpcObject.class idiom as
    // launcher/Launcher.qml's killWindows/stashSlots), same blacklist-array
    // style as launcher/Games.qml's blacklistedNamePatterns - add more
    // regexes here as other games turn out to need it
    readonly property var mouseGrabAppPatterns: [/^Minecraft\*?\b/i]
    readonly property var mouseGrabMonitorNames: {
        const names = new Set();
        for (const t of Hyprland.toplevels.values) {
            const cls = (t.lastIpcObject && t.lastIpcObject.class) ? t.lastIpcObject.class : "";
            const matches = popupWindow.mouseGrabAppPatterns.some(re => re.test(cls) || re.test(t.title));
            if (matches && t.workspace && t.workspace.monitor)
                names.add(t.workspace.monitor.name);
        }
        return names;
    }

    readonly property string targetScreenName: {
        for (const name of popupWindow.monitorOrder) {
            const mon = Hyprland.monitors.values.find(m => m.name === name);
            const hasFullscreen = mon && mon.activeWorkspace && mon.activeWorkspace.hasFullscreen;
            // stable mode (the pointer-grab fix) only skips real fullscreen
            // monitors, so a windowed game no longer pushes popups away -
            // the fixed-size window is what keeps its pointer grab intact.
            // The game-pattern check is the old, non-stable behavior
            const hasMouseGrabApp = !Notifications.stableMode && popupWindow.mouseGrabMonitorNames.has(name);
            if (mon && !hasFullscreen && !hasMouseGrabApp)
                return name;
        }
        return popupWindow.monitorOrder[0];
    }

    screen: Quickshell.screens.find(s => s.name === popupWindow.targetScreenName) ?? Quickshell.screens[0] ?? null

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-popups"

    anchors {
        top: true
        right: true
    }
    margins {
        top: 6
        right: 8
    }

    exclusiveZone: 0
    color: "transparent"

    // Notifications.stableMode: keep the layer surface one fixed
    // size forever instead of resizing 1x1 <-> content on every popup, and
    // limit its input to the popup column (empty = click-through when
    // nothing is showing). Every resize is a layer-surface geometry change
    // Hyprland reacts to, which is the suspected trigger of the pointer
    // flicks/focus loss in games
    implicitWidth: Notifications.stableMode ? 320 : popupColumn.implicitWidth
    implicitHeight: Notifications.stableMode ? 600 : popupColumn.implicitHeight
    mask: Notifications.stableMode ? stableMask : null

    Region {
        id: stableMask
        item: popupColumn
    }

    ColumnLayout {
        id: popupColumn
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 6

        Repeater {
            model: Notifications.popupEntries

            NotificationItem {
                id: item
                required property var modelData

                entry: modelData

                // counted from when the notification arrived, not from when
                // this delegate was created - the Repeater's model is a
                // plain array that gets replaced on every add/expire, which
                // rebuilds every delegate, so a per-delegate countdown
                // restarted from zero each time another popup expired
                // (3 popups meant 3x the timeout in a row)
                Timer {
                    running: true
                    interval: {
                        const total = item.entry.expireTimeout > 0 ? item.entry.expireTimeout : Notifications.defaultTimeout;
                        return Math.max(50, total - (Date.now() - item.entry.time.getTime()));
                    }
                    onTriggered: Notifications.expirePopup(item.entry.id)
                }

                onDismissRequested: Notifications.dismissPopup(item.entry.id)
            }
        }
    }
}
