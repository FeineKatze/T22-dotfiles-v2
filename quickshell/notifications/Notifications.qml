pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

QtObject {
    id: root

    property bool muted: false
    property bool centerVisible: false

    // logs every incoming notification's app, desktop entry and actions to
    // the Quickshell log (qs log) - toggled via `qs ipc call notifications debug`
    property bool debugLogging: false

    // fixes the pointer flicks / lost grab in games when a popup appears:
    // on = popups always on the first monitor (DP-1) in a never-resizing,
    // click-through-when-empty window; off = the old setup (popups move off
    // monitors with a fullscreen client or a game, window resizes with its
    // content) - toggled via `qs ipc call notifications stableMode`
    property bool stableMode: true

    property var popupEntries: []
    property var historyEntries: []

    readonly property int historyLimit: 50
    readonly property int defaultTimeout: 5000

    property int _localIdCounter: -1

    // for locally-generated entries (e.g. alarms) with no backing DBus Notification
    // buttons: optional [{label, run: () => void}] shown on the popup;
    // timeout: popup lifetime in ms (default Notifications.defaultTimeout)
    function notifyLocal(appName, summary, body, urgency, buttons, timeout) {
        const entry = {
            id: root._localIdCounter--,
            appName: appName,
            appIcon: "",
            summary: summary,
            body: body,
            urgency: urgency ?? NotificationUrgency.Normal,
            image: "",
            expireTimeout: timeout ?? -1,
            time: new Date(),
            notif: null,
            buttons: buttons ?? []
        };

        root.historyEntries = [entry, ...root.historyEntries].slice(0, root.historyLimit);
        root.popupEntries = [entry, ...root.popupEntries];
    }

    // extra popup buttons added by rule, on top of nothing the app sent
    // itself. Each rule: { match: entry => bool, label: string,
    // run: entry => void }, eg.
    //   { match: e => e.appName === "Discord", label: "Open",
    //     run: e => Quickshell.execDetached(["vesktop"]) }
    // Empty for now
    readonly property var buttonTriggers: []

    // the entry's own buttons (notifyLocal) plus any matching trigger rules.
    // Both shapes are {label, run}; run gets the entry (own buttons ignore it)
    function buttonsFor(entry) {
        return (entry.buttons ?? []).concat(root.buttonTriggers.filter(t => t.match(entry)));
    }

    // per-app right-click overrides, checked before the app's own "default"
    // action. Each rule: { match: entry => bool, run: entry => void }.
    // Hyprshot sends no actions but passes the saved file as notify-send's
    // -i icon, which Quickshell exposes as image "image://icon/<abs path>"
    // (appIcon stays empty)
    readonly property string absIconPrefix: "image://icon/"
    readonly property var rightClickRules: [
        {
            match: e => e.appName === "Hyprshot" && e.image.startsWith(root.absIconPrefix + "/"),
            run: e => Quickshell.execDetached(["feh", e.image.slice(root.absIconPrefix.length)])
        }
    ]

    // returns true if a rule handled it, so the caller can fall back to the
    // notification's own default action
    function handleRightClick(entry) {
        const rule = root.rightClickRules.find(r => r.match(entry));
        if (!rule)
            return false;
        rule.run(entry);
        return true;
    }

    function makeEntry(notification) {
        return {
            id: notification.id,
            appName: notification.appName,
            appIcon: notification.appIcon,
            summary: notification.summary,
            body: notification.body,
            urgency: notification.urgency,
            image: notification.image,
            expireTimeout: notification.expireTimeout,
            time: new Date(),
            notif: notification
        };
    }

    property NotificationServer server: NotificationServer {
        bodySupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: notification => {
            notification.tracked = true;

            if (root.debugLogging) {
                const acts = notification.actions.map(a => a.identifier + "=" + a.text);
                console.log("[notif]", "app=" + notification.appName, "desktopEntry=" + notification.desktopEntry, "summary=" + notification.summary, "appIcon=" + notification.appIcon, "image=" + notification.image, "actions=[" + acts.join(", ") + "]");
            }

            const entry = root.makeEntry(notification);
            root.historyEntries = [entry, ...root.historyEntries].slice(0, root.historyLimit);

            if (!root.muted)
                root.popupEntries = [entry, ...root.popupEntries];

            notification.closed.connect(reason => {
                root.popupEntries = root.popupEntries.filter(e => e.id !== notification.id);
            });
        }
    }

    // called by the popup's own timeout timer
    function expirePopup(id) {
        const entry = root.popupEntries.find(e => e.id === id);
        if (entry && entry.notif)
            entry.notif.expire();
        root.popupEntries = root.popupEntries.filter(e => e.id !== id);
    }

    // called on left-click; an explicit dismiss means it's been seen, so drop it from history too
    function dismissPopup(id) {
        const entry = root.popupEntries.find(e => e.id === id);
        if (entry && entry.notif)
            entry.notif.dismiss();
        root.popupEntries = root.popupEntries.filter(e => e.id !== id);
        root.historyEntries = root.historyEntries.filter(e => e.id !== id);
    }

    function dismissHistory(id) {
        root.historyEntries = root.historyEntries.filter(e => e.id !== id);
    }

    function clearHistory() {
        root.historyEntries = [];
    }

    function toggleCenter() {
        root.centerVisible = !root.centerVisible;
    }

    function toggleMute() {
        root.muted = !root.muted;
    }
}
