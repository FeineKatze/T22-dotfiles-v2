pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads browser bookmarks for the "b <query>" launcher prefix. Firefox/Floorp
// keep bookmarks in a locked-while-running sqlite db, so this shells out to
// copy it to our cache dir first, then queries the copy - see refreshProcess.
QtObject {
    id: root

    // flat list of every bookmark (no folders), newest first, same
    // title+url deduped - what "b <query>" searches
    property var allBookmarks: [] // [{ kind: "bookmark", title, url, depth: 0 }]

    // folder tree for the default (no query) view: top level = whatever sits
    // directly in Firefox's menu/toolbar/unfiled/mobile roots. Folders carry
    // their own sorted subfolders/bookmarks
    property var topFolders: [] // [{ id, title, folders: [...], bookmarks: [...] }]
    property var topBookmarks: [] // [{ id, title, url }]

    // browser-default bookmark folders nobody wants in the launcher
    readonly property var hiddenFolderTitles: ["Mozilla Firefox", "Ablaze Floorp"]

    function refresh() {
        root.refreshProcess.running = true;
    }

    function byTitle(a, b) {
        return a.title.localeCompare(b.title, undefined, {
            sensitivity: "base"
        });
    }

    // the default view as one flat, grid-ready list: folders alphabetically
    // first, then the folder-less bookmarks alphabetically - and an expanded
    // folder splices its own contents (subfolders first, then bookmarks, same
    // rule) in right after itself. `expanded` is a { folderId: true } map
    function flatten(expanded) {
        const out = [];
        const walk = (folders, bookmarks, depth) => {
            for (const f of folders) {
                const open = !!expanded[f.id];
                out.push({
                    kind: "folder",
                    id: f.id,
                    title: f.title,
                    url: "",
                    depth: depth,
                    open: open
                });
                if (open)
                    walk(f.folders, f.bookmarks, depth + 1);
            }
            for (const b of bookmarks) {
                out.push({
                    kind: "bookmark",
                    id: b.id,
                    title: b.title,
                    url: b.url,
                    depth: depth
                });
            }
        };
        walk(root.topFolders, root.topBookmarks, 0);
        return out;
    }

    function parse(text) {
        const rootGuids = ["menu________", "toolbar_____", "unfiled_____", "mobile______"];
        const nodes = {};
        const order = [];

        for (const line of text.split("\n")) {
            if (line.length === 0)
                continue;
            const [id, parent, type, guid, title, url, modified] = line.split("\t");
            const node = {
                id: parseInt(id, 10),
                parent: parseInt(parent, 10),
                type: parseInt(type, 10),
                guid: guid,
                title: title,
                url: url ?? "",
                modified: parseInt(modified ?? "0", 10),
                folders: [],
                bookmarks: []
            };
            nodes[node.id] = node;
            order.push(node);
        }

        const topFolders = [];
        const topBookmarks = [];
        const flat = [];
        for (const n of order) {
            if (rootGuids.includes(n.guid))
                continue;
            const parentNode = nodes[n.parent];
            if (!parentNode)
                continue;
            const isTop = rootGuids.includes(parentNode.guid);
            if (n.type === 2) {
                // never attached to its parent, so neither the folder nor
                // anything inside it is reachable (including from search)
                if (root.hiddenFolderTitles.includes(n.title))
                    continue;
                (isTop ? topFolders : parentNode.folders).push(n);
            } else if (n.type === 1) {
                if (n.title.length === 0 || n.url.startsWith("place:"))
                    continue;
                (isTop ? topBookmarks : parentNode.bookmarks).push(n);
            }
        }

        // only what's reachable from a real root (tag folders and orphans
        // are never walked) and sorted per level
        const sortTree = f => {
            f.folders.sort(root.byTitle);
            f.bookmarks.sort(root.byTitle);
            f.folders.forEach(sortTree);
        };
        topFolders.sort(root.byTitle);
        topBookmarks.sort(root.byTitle);
        topFolders.forEach(sortTree);

        const collect = f => {
            f.bookmarks.forEach(b => flat.push(b));
            f.folders.forEach(collect);
        };
        topBookmarks.forEach(b => flat.push(b));
        topFolders.forEach(collect);

        flat.sort((a, b) => b.modified - a.modified);
        const seen = new Set();
        const deduped = flat.filter(b => {
            // same bookmark filed in multiple folders - keep the most
            // recently modified one
            const key = b.title + "\t" + b.url;
            if (seen.has(key))
                return false;
            seen.add(key);
            return true;
        }).map(b => ({
                    kind: "bookmark",
                    id: b.id,
                    title: b.title,
                    url: b.url,
                    depth: 0
                }));

        root.topFolders = topFolders;
        root.topBookmarks = topBookmarks;
        root.allBookmarks = deduped;
    }

    property Process refreshProcess: Process {
        command: ["bash", "-c", `
            set -e
            cache="${Quickshell.env("HOME")}/.cache/quickshell"
            mkdir -p "$cache"
            src=$(find "${Quickshell.env("HOME")}/.floorp" "${Quickshell.env("HOME")}/.mozilla/firefox" -maxdepth 2 -name "places.sqlite" -printf "%T@ %p\\n" 2>/dev/null | sort -rn | head -1 | cut -d" " -f2-)
            if [ -z "$src" ]; then exit 0; fi
            cp "$src" "$cache/launcher-bookmarks.sqlite"
            cp "$src-wal" "$cache/launcher-bookmarks.sqlite-wal" 2>/dev/null || true
            cp "$src-shm" "$cache/launcher-bookmarks.sqlite-shm" 2>/dev/null || true
            sqlite3 -readonly -separator $'\\t' "$cache/launcher-bookmarks.sqlite" "SELECT b.id, b.parent, b.type, b.guid, REPLACE(REPLACE(COALESCE(b.title, ''), char(9), ' '), char(10), ' '), COALESCE(p.url, ''), b.lastModified FROM moz_bookmarks b LEFT JOIN moz_places p ON b.fk = p.id WHERE b.type IN (1, 2) ORDER BY b.position;"
        `]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
        onExited: running = false
    }
}
