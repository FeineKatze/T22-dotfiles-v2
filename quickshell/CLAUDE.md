# CLAUDE.md

Guidance for Claude Code (claude.ai/code) when working in this repository.

## What this is

A [Quickshell](https://quickshell.outfoxxed.me/) desktop shell for Hyprland, written entirely in QML: top bar, notifications, launcher, alt-tab switcher, notes window, alarms/calendar center, network panel, volume OSD and a polkit agent. Quickshell 0.3.0 (Arch package). No build system, no tests, no CI. It is a git repo (`master`, dotfiles-style commits) and auto-reloads on file save.

## Commands

- Run: `qs` (or `quickshell`) auto-loads `shell.qml` from this directory.
- Full restart: `qs kill && qs & disown`. Run `qs` in the foreground to see real QML errors when a restart fails.
- Lint: `qmllint <File>.qml`. Format: `qmlformat <File>.qml`. No project lint config.
- Logs: `qs log` (or `/run/user/1000/quickshell/by-id/<id>/log.qslog`). Check after a reload; silently dropped delegates and `qt.svg.draw` warnings show up there, not as errors.
- IPC (used by Hyprland binds in `~/.config/hypr/modules/`): `qs ipc call launcher|notes|notifications|switcher toggle`, plus `switcher next|prev|confirm|cancel` for the hold-to-cycle alt-tab submap. Debug toggles on the `notifications` target: `debug` (logs every incoming notification's app/desktopEntry/appIcon/image/actions to `qs log`) and `stableMode` (see Conventions).
- `.qmlls.ini` is a symlink into a Quickshell runtime dir. Don't hand-edit it.
- `qmllint` quirks: `shell.qml` always exits 255 with no output (pre-existing, ignore). A silent 255 on another file means a real parse problem (eg. `a?.b.find(...)` chains) - rewrite without optional chaining. Run it from the repo dir (relative imports).
- The repo root is `~/.config` (not this folder): `git stash`/`reset` touch fish, hypr, yazi etc. too. Never stash.
- Restart QS power tile (`Launcher.powerOptions`): runs `setsid -f bash -c "pkill -x qs; pkill -x quickshell; wait...; setsid qs"`. `setsid -f` is required - as a plain child the script died with qs right after the first `pkill`. It still has TEMP logging to `/tmp/qs-restart.log`; remove that logging once restarts have been reliable for a while.

## Hot reload vs restart (important)

- Editing existing files hot-reloads.
- A **brand-new singleton**, or an **existing singleton gaining a new `import`**, needs a full `qs kill && qs &` restart. Hot reload does not register it.
- Singletons are `pragma Singleton` + `QtObject` roots. `QtObject` has no default property, so children (`Instantiator`, `FileView`, `Process`) must be assigned to named properties, e.g. `property Instantiator x: Instantiator {...}`. A bare child fails with "Cannot assign to non-existent default property".
- Every module directory has a `qmldir` listing its types (`singleton Foo 1.0 Foo.qml` / `Foo 1.0 Foo.qml`). A new file must be added there. `shell.qml` imports each module dir (`import "./launcher"` etc.), and `shared/` is imported as `"../shared"` from inside modules.

## Layout

Modules, one directory each. `shell.qml` is the entry point (`//@ pragma UseQApplication`).

- `shell.qml`: `IpcHandler`s, one `PanelWindow` bar per monitor (via `Variants` over `Quickshell.screens`), and the global windows (`Center`, `HotCorner`, `VolumeOsd`, `PolkitDialog`, `LauncherWindow`, `NotesWindow`, per-screen `SwitcherWindow`, `Popups`).
- `shared/Theme.qml`: singleton with all colors, fonts, radii and bar sizing. Use it instead of literals.
- `bar/`: bar widgets, composed left to right in `shell.qml`: `Workspaces`, `Tray`, `Mpris`, `ActiveWindow`, `Network`, `Pipewire`, `Clock`, `Power`.
- `notifications/`: `Notifications` singleton (DBus server, history, local `notifyLocal(appName, summary, body, urgency, buttons, timeout)`), `Popups` (toast window), `NotificationItem`, `Center` (history panel, has a mute/bell button toggling `Notifications.muted` = popups hidden but still in history), `HotCorner`. Click on a popup dismisses it; right-click runs a per-app override from `Notifications.rightClickRules` (Hyprshot -> `feh <screenshot>`; the path arrives as `image = "image://icon/<abs path>"`, `appIcon` is empty) and otherwise the app's own `default` action (eg. focus Vesktop). `Notifications.buttonTriggers` (empty) is the hook for rule-based popup buttons; entries made by `notifyLocal` can carry their own `buttons`. Popup lifetime is counted from the entry's arrival time, not delegate creation (the Repeater's array model rebuilds every delegate on each change, which used to restart all timers).
- `launcher/`: `Launcher` singleton + `LauncherWindow`. Modes (`search`, `power`, `pinned`, `stash`) and prefix commands in the search box: `g ` (web search), `b ` (bookmarks), `kill `, `s ` (Steam/Epic games), `m ` (Prism/Minecraft instances), `>` (shell), plus calculator/unit/currency/time conversion (`calculator.js`, `converter.js`). `Bookmarks` (Floorp sqlite), `Games` (see below), tile components per grid (`AppTile`, `PinnedTile`, `BookmarkTile`, `GameTile`, `KillTile`, `StashTile`, `PowerTile`). All grids are 5 wide, 3 rows visible, uncapped and scrolling (a `Flickable` + `ensureSelectedVisible()` per grid).
- `switcher/`: Win7-style alt-tab, `displayMode` picks focused monitor vs all.
- `notes/`: floating notes window (text notes + checklists, Ctrl+1-9 slots, Ctrl+N new, Ctrl+W close - closing the only tab of a mode just clears it). The text editor scrolls to keep the caret visible; plain Left/Right stop at line starts/ends (only Up/Down change lines). `Notes.closeNote()` must move the active index *before* assigning the shortened array, or the editor writes an empty note back and the tab "survives".
- `alarms/`: alarms, timers, appointments, Bavarian holiday/school-holiday ICS data, settings; surfaced via `bar/Clock.qml`. Their sound is `paplay` (`Alarms._playSound`), and `notifyLocal` entries always show a popup (they bypass `Notifications.muted`).
- `network/`: `Connectivity` singleton + `NetworkCenter` popup (Wi-Fi and Bluetooth tabs) opened from `bar/Network.qml`.
- `usb/`: `Usb` singleton, started from `shell.qml` via `Usb.init()`. `udevadm monitor` triggers an `lsblk` rescan (diffed against known hotplug filesystems); plug/unplug plays a `pw-play` sound and a local notification, and the plug-in one has a "Mount & open" button (udisksctl mount, then `kitty yazi <mountpoint>`). Local notifications take buttons via `Notifications.notifyLocal(..., buttons, timeout)`.
- `osd/`: volume/network OSD. `polkit/`: polkit agent dialog.

## Conventions and gotchas

- Style: font `"JetBrainsMono Nerd Font Propo"`, bold, text `#B0E0E6`; translucent dark fills; tooltips/popups use `Theme.tooltipBg`/`tooltipBorder`/`tooltipRadius`. Nerd Font glyphs are written as `String.fromCodePoint(0xF....)`. Verify a codepoint exists in the font before using it.
- Popup + tab-chip pattern: copy from `bar/Clock.qml` / `alarms/AlarmsCenter.qml` (`PopupWindow` + `HyprlandFocusGrab { windows; active; onCleared }`). Use **one** shared focus grab for multi-window surfaces (see the switcher in `shell.qml`); several simultaneous grabs fight each other.
- Perf pattern: timers/polling run only while visible/hovered (see `Mpris.qml`).
- Fullscreen handling: a top-layer surface can render *under* a fullscreen window while still capturing pointer input. The bar unmaps on fullscreen monitors (`shell.qml`), and `notifications/Popups.qml` picks the first monitor in `monitorOrder` with no fullscreen client **and** no window matching `mouseGrabAppPatterns` (windowed games that capture the pointer, currently Minecraft). Add regexes there for other games. That monitor-avoidance setup is only used when `Notifications.stableMode` is off (toggle: `qs ipc call notifications stableMode`). Stable mode, on by default, only skips monitors with a real fullscreen client (DP-1 -> DP-2 -> HDMI-A-1) and uses a fixed-size popups window with an input mask limited to the popup column, because resizing the popups layer surface made Hyprland drop Minecraft's pointer grab. A windowed game no longer moves popups in stable mode.
- Machine-specific: `shell.qml`'s `wsRanges` (`DP-1` 1-5, `DP-2` 6-10, `HDMI-A-1` 11-13) and `Popups.qml`'s `monitorOrder` hardcode this machine's three monitors (all scale 1). Prism roots in `Games.prismRoots` include a second-disk path (`/run/media/christopher/Volume/PrismLauncher`).
- Hyprland's `HyprlandToplevel` has no `class` property. Use `(t.lastIpcObject && t.lastIpcObject.class) ? t.lastIpcObject.class : ""`.
- Qt Quick `clip: true` clips to the bounding box only, never to a rounded `radius`. Per-item `MultiEffect` masking does not scale (GPU buffer exhaustion at ~47 tiles); rounded tile corners use a pre-rendered PNG overlay (`launcher/assets/corner-cover.png`, see `GameTile.qml`).
- `Quickshell.iconPath` resolves once per binding. A newly installed app's icon may not appear until `qs` restarts (a tick-based re-resolve was tried and did not help).
- Hyprland (config lives in `~/.config/hypr/modules/`, outside this repo): `windows_workspaces.lua` has `hl.layer_rule({ match = { namespace = "quickshell-popups" }, no_anim = true })` - the popups window used to visibly grow/shrink from the top-right corner. Popup (xdg_popup) fade animations still apply to `PopupWindow`s: closing one that sits where another opens leaves a fading ghost, so close popups immediately instead of debouncing when another takes their place.
- `bar/Clock.qml` hover calendar: opens only after the cursor rests 1 s (`calendarOpenDelay`), the wheel does nothing until it is open, and opening the alarms popup (left click) closes it immediately and suppresses it (`calendarSuppressed`) until the cursor actually leaves the clock (the alarms popup's focus grab swallows hover, so hover "returns" with no cursor movement when it closes; `suppressReleaseTimer` clears it 300 ms after closing if the cursor is elsewhere).
- Calculator/converter (`calculator.js`, `converter.js`, both `.pragma library`, test with `node` after stripping the pragma line): constants `pi`/`π`/`e`/`tau` only count when combined with an operator (a bare `e` must still search apps); functions `sqrt()`, `ln()` (natural), `lg()` (base 10) and `logY()` with the base glued to the name (`log2(8)` = 3, `log2.5(6.25)`; a bare `log()` is not accepted); domain errors print `Error`; numbers are printed with 12 significant digits (`toPrecision(12)`) to hide float noise; `H:MM + H:MM` duration math; decimal hours `1.5h + 0.25h` -> `01.75h` (two decimals, 2-digit hours) and a lone `1.25h` -> `01:15h` (the dot is required); `evaluateClock`: `3:30 pm` -> `15:30`, `15:30` -> `3:30 PM` (24h side needs a 2-digit hour); timezone queries (`3:30 pm est` / `15:30 est`) accept 12h or 24h but always answer in 24h German time.
- The `qt.svg.draw: buffer size too big` warnings in the log are harmless and their source was never found (not the tray icons); the two `desktop entry (no =) "\t"` warnings come from SteamVR's `valve-*vrmonitor.desktop` files.

## Games integration (`launcher/Games.qml`)

- Steam: `libraryfolders.vdf` and `appmanifest_*.acf` parsed with the hand-written `vdf.js` (`.pragma library`). Art comes from `appcache/librarycache`, found with a single `find -maxdepth 3` sweep (covers both flat and hash-subdir layouts). Launch via `xdg-open steam://rungameid/<id>`.
- Epic (Heroic/legendary): installed list from `~/.config/heroic/legendaryConfig/legendary/installed.json`. Cover URLs come from legendary's `metadata/<app>.json` `keyImages` (`DieselGameBoxTall` preferred) and are cached once into `~/.cache/quickshell/epic-covers`. Heroic's own icon cache is unreliable (truncated `.jpg.$$N` files). Launch via `heroic://launch/legendary/<id>`.
- Tiles: Steam/Epic tiles carry a small source badge (Steam glyph / `md-unreal` for Epic, `GameTile.badge`); Prism tiles show their Prism group as a pill (`GameTile.groupLabel`).
- Prism groups: read from `instgroups.json` (`<root>/instgroups.json`, falling back to `<root>/instances/instgroups.json` - on this machine it is the latter) via `jq` in the scan script. `m <text>` also matches group names; instances in groups Prism marks `"hidden": true` (eg. "Old") are left out unless the query names that group (`m old`).
- Prism: instances scanned from `prismRoots`. Built-in icons (grass etc.) are compiled into the binary, so equivalent SVGs are fetched once from the PrismLauncher repo into `~/.cache/quickshell/prismlauncher-icons`. `iconKey == "default"` aliases to `grass`. Launch with `prismlauncher --launch <id>` and **no `-d` flag** (it overrides Prism's configured data dir and opens a fresh setup).
- Blacklists (`blacklistedNamePatterns`, `blacklistedIds`) hide Proton/SLR/redistributables and Civ6 DLC entries. Hardcoded on purpose, no config file yet.
- Tile/icon preference toggle persists to `~/.cache/quickshell/launcher-games-icon-pref.json`.

## Bookmarks (`b `, `launcher/Bookmarks.qml`)

- The places.sqlite copy is queried for all bookmarks *and* folders (id, parent, type, guid, title, url, lastModified) and parsed in JS into a tree rooted at Firefox's menu/toolbar/unfiled/mobile roots (tag folders are never reachable). `Bookmarks.hiddenFolderTitles` (`Mozilla Firefox`, `Ablaze Floorp`) drops those folders and everything inside, search included.
- No query: folder tiles first (A-Z), then top-level folder-less bookmarks (A-Z). Enter/click on a folder expands/collapses it inline (`Launcher.expandedFolders`, reset on open), splicing its subfolders then bookmarks after it; expanded children get a left accent line. `b <text>` searches all bookmarks flat (deduped, newest first), no folders. Enter on a bookmark opens it with `xdg-open`.

## Persistence

`FileView` + `JsonAdapter` (`writeAdapter()`) is the standard pattern. Files:

- `~/.local/share/quickshell/`: `pinned.json`, `notes.json`, `ics/` (holiday data).
- `~/.cache/quickshell/`: `launcher-usage.json`, `currency-rates.json`, `launcher-bookmarks.sqlite`, games caches (above).

## Testing UI by hand

- The user runs in non-auto-approval mode: every Bash call needs a manual approval click, which steals Wayland focus and makes `HyprlandFocusGrab` close the launcher. So an open, type, screenshot test must be **one atomic Bash call**:
  ```bash
  qs ipc call launcher toggle; sleep 0.4; wtype "m "; sleep 1.5; grim <scratchpad>/shot.png; echo done
  ```
- `wtype` (keyboard) and `grim` (screenshot, all monitors in one image; crop with PIL) are installed. No mouse-click tool exists, so anything needing a click must be verified another way (e.g. edit the persisted JSON).
- When editing files, use the Edit/Write tools, not Python or sed scripts, so the user can see the changes.
- The Bash sandbox (when on) blocks D-Bus and sockets, so `qs ipc`, `notify-send`, `ratbagctl`, and starting `qs` itself fail there, and it hides `/home/christopher` (except the repo and the scratchpad) and `/run/media`. The Read tool is not sandboxed. Ask the user to run such commands with `! <cmd>` and paste the output. Videos: extract frames with `ffmpeg` into the scratchpad and Read the PNGs (a 4 fps contact sheet first, then zoom to ~20 fps around the moment).

## Related config outside this repo

- `~/.config/yazi/yazi.toml`: an `unmount` opener (finds the device with `findmnt -n -M <mountpoint>`, runs `udisksctl unmount -b`, notifies via `notify-send`) offered last for folders matching `url = "/run/media/*/*/"` (yazi `url` patterns only match folders when they end in `/`). Opener scripts only receive the selected path if they contain a `%s1` placeholder - a plain `$1` is empty, and `findmnt -M ""` then returns `/` (the root partition!).
- `~/.config/hypr/modules/`: `binds.lua` (hyprshot binds, media keys via `playerctl`, `qs ipc` binds), `my_programs.lua`, `stash.lua`, `windows_workspaces.lua` (layer rules).

## Working style / open items

- Answer exploratory questions briefly with a recommendation; when told "don't do anything yet", only discuss. Ask clarifying questions when the user says so. Verify by running (node tests, lint) and say plainly when something could not be tested.
- Open: the notification center's single bell button (do-not-disturb) was meant to be split into "mute sound" and "hide notifications". Not started: the shell plays no sound for incoming notifications (only alarm/timer via `paplay` and USB plug/unplug via `pw-play`), so what "mute sound" should cover needs a decision (USB sounds only / USB + alarms / add an incoming-notification ping).
