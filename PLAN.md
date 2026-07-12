# WhichSpace — Swift Implementation Plan

A tiny macOS overlay app in **Swift** that shows Android-style dots in a small,
transparent, click-through, always-on-top window, indicating which Space (virtual
desktop) is currently active. Final deliverable: **`WhichSpace.app`**, built from
the VS Code project in [whichspace/](whichspace/).

**Environment (verified):** macOS 26.3.1 (Tahoe, arm64), Swift 6.2.1 / `swiftc`
available (Xcode 15 developer dir). No Xcode project needed — plain `swiftc` build.

---

## ✅ Checklist (critical points)

- [x] **Research verified**: private Space API works on macOS 26.3.1, zero permission prompts (compiled probes, see [spike/](spike/))
- [x] **Swift spike compiled & ran**: `swiftc` + 3-line bridging header prints "Space 3 of 5" correctly
- [x] **Git initialized in repo root** `/Users/mschmidbartl/Desktop/WhichSpace/` — *not* in `whichspace/`; root can hold non-VS-Code files (PLAN.md, spike/, …)
- [x] **Code lives in `whichspace/` subdirectory** (open this folder in VS Code)
- [x] **VS Code task "Build"** — runs `./build.sh`, produces `WhichSpace.app` (default build task, ⇧⌘B)
- [x] **VS Code task "Dev"** — kills a running instance, builds, and runs the app
- [x] **SpaceModel**: current/total Space from `CGSCopyManagedDisplaySpaces`, fullscreen spaces filtered (`TileLayoutManager`), active display matched
- [x] **Overlay window**: borderless, transparent, shadow-free, `.statusBar` level, click-through, on all Spaces
- [x] **Dots view**: dark pill + white dots, current Space highlighted, dims when a fullscreen space is active
- [x] **Live updates**: NSWorkspace observer (its *own* notificationCenter) + 1 s timer fallback + screen-change observer
- [x] **Menu-bar item**: shows Space number; menu with Position / Hide Dots / Start at Login / Quit
- [x] **`WhichSpace.app` generated**: `build.sh` bundles + ad-hoc codesigns; **compiles and runs stably (verified)**
- [x] **Manual verification by user**: dots visible on all Spaces, highlight follows Space switches
- [x] **Overlay stays pinned during the swipe animation** (user-confirmed): window lives in a private SkyLight space outside the sliding managed-space layer — see `SpacePinner.swift` and "Critical implementation details" §7
- [x] **Pill opacity reduced** (15 % black) so text beneath stays readable
- [ ] **Start at Login enabled** (menu-bar toggle; do when happy with everything)
- [ ] First git commit (repo initialized, nothing committed yet)

---

## Project structure

```
/Users/mschmidbartl/Desktop/WhichSpace/     ← git root (this session's root)
├── .git/                                   ← initialized HERE, not in whichspace/
├── .gitignore                              ← ignores build products
├── PLAN.md                                 ← this file
├── spike/                                  ← verified proof-of-concept (kept)
│   ├── bridge.h
│   └── spike.swift
└── whichspace/                             ← the VS Code project (open this in VS Code)
    ├── .vscode/
    │   └── tasks.json                      ← "Build" and "Dev" tasks
    ├── Sources/
    │   ├── bridge.h                        ← 3 private CGS declarations (verified)
    │   ├── main.swift                      ← bootstrap, AppDelegate, .accessory policy
    │   ├── SpaceModel.swift                ← query + parse → SpaceInfo(current, total, isFullscreen)
    │   ├── OverlayWindow.swift             ← borderless clear window: on-top, all-Spaces, click-through
    │   ├── DotsView.swift                  ← NSView draw(_:): pill + dots
    │   ├── Triggers.swift                  ← NSWorkspace observer + timer fallback
    │   ├── StatusItem.swift                ← menu-bar icon: position/hide/login/quit
    │   └── Settings.swift                  ← UserDefaults-backed position & hidden state
    ├── Info.plist                          ← LSUIElement=true (no Dock icon)
    ├── build.sh                            ← swiftc → WhichSpace.app + ad-hoc codesign
    └── WhichSpace.app                      ← build output (gitignored)
```

### VS Code tasks (`whichspace/.vscode/tasks.json`)

| Task | What it does |
|---|---|
| **Build** | `./build.sh` — compile all sources, assemble `WhichSpace.app`, ad-hoc codesign. Default build task (⇧⌘B). |
| **Dev** | `pkill -x WhichSpace; ./build.sh && ./WhichSpace.app/Contents/MacOS/WhichSpace` — restart-build-run cycle; terminate with the trash-can/Ctrl+C or the app's Quit menu. |

Run via *Terminal → Run Task…* (or ⇧⌘B for Build). Open **`whichspace/`** as the
VS Code workspace folder, not the repo root.

---

## Technology decision

**Swift, plain `swiftc`, no Xcode project.** Chosen over PureBasic (previous plan
iteration) because the one private-API piece maps to Swift with a 3-line bridging
header — and the reference implementation ([gechr/WhichSpace](https://github.com/gechr/WhichSpace),
actively maintained) is itself Swift. Everything else (transparent window, custom
drawing, notifications, status item) is plain public AppKit.

### ✅ Verified on this machine (2026-07-05)

The riskiest piece was **built and run successfully** — see [spike/](spike/):

```
swiftc -import-objc-header bridge.h spike.swift -o spike -framework CoreGraphics
./spike
→ Active display: 37D8832A-2D66-02CA-B9F7-8F30A301B230
→ Display …: Space 3 of 5  (current id 997, fullscreen spaces: 0)
```

This proves, on macOS 26.3.1: the private `CGSCopyManagedDisplaySpaces` /
`CGSMainConnectionID` / `CGSCopyActiveMenuBarDisplayIdentifier` calls **link against
CoreGraphics and return correct live data**, with **zero permission prompts** (no
Accessibility/Screen Recording/TCC). Fullscreen-app spaces are filterable via their
`TileLayoutManager` key, so dot numbering matches Mission Control.

Only consequence of private API: no Mac App Store (Guideline 2.5.1) — irrelevant here.

---

## Critical implementation details (recap)

1. **Space query** (`SpaceModel.swift`): `CGSCopyManagedDisplaySpaces` returns one
   dict per display. Use `takeRetainedValue()` (it's a `Copy` function — we own it).
   Pick the display matching `CGSCopyActiveMenuBarDisplayIdentifier` (fall back to
   entry 0, the `"Main"` entry when "Displays have separate Spaces" is off). The
   `"Spaces"` array is in Mission Control left-to-right order; entries with
   `"TileLayoutManager"` are fullscreen-app spaces — excluded from numbering. If the
   current `ManagedSpaceID` isn't among user spaces → a fullscreen space is active
   (`isFullscreen`, dots dim, menu bar shows ▣). Parse defensively (`as?`, return
   `nil`) so an OS change degrades gracefully instead of crashing. Tahoe's extra
   `wsid`/`WindowManagerInfo` keys are additive — ignored.
2. **Overlay window** (`OverlayWindow.swift`): `.borderless`, `isOpaque=false`,
   `backgroundColor=.clear`, `hasShadow=false`, `level=.statusBar`,
   `ignoresMouseEvents=true` (click-through),
   `collectionBehavior=[.canJoinAllSpaces, .stationary, .ignoresCycle]`,
   `orderFrontRegardless()` (no activation needed). Position from
   `NSScreen.main.visibleFrame` (respects Dock/menu bar), 5 options via settings.
3. **Updates** (`Triggers.swift`): observer on **`NSWorkspace.shared.notificationCenter`**
   (`NotificationCenter.default` silently receives nothing for workspace
   notifications) for `activeSpaceDidChangeNotification` (~instant), plus a 1 s
   timer — covers the documented gap where **no notification fires when switching
   between two fullscreen apps** — plus `didChangeScreenParametersNotification`
   for display changes. Redraw only when `SpaceInfo` actually changed.
4. **App identity**: `.accessory` activation policy + `LSUIElement=true` → no Dock
   icon, no menu-bar takeover. Menu-bar `NSStatusItem` is the only control surface
   (a click-through app is otherwise unquittable except via `kill`).
5. **Build** (`build.sh`): one `swiftc` invocation with
   `-import-objc-header Sources/bridge.h -framework AppKit -framework CoreGraphics -O`,
   manual bundle assembly, `codesign --force -s -` (ad-hoc; fine for a
   locally-built personal app, no notarization needed).
6. **Start at Login**: `SMAppService.mainApp.register()` — requires running from a
   real `.app` bundle; toggle lives in the status-bar menu.
7. **Pinning during the space-switch animation** (`SpacePinner.swift`): ordinary
   windows — at ANY window level (25/101/1000 all tested) — slide with the space
   transition. `.canJoinAllSpaces` makes it worse: its sticky tag renders the window
   inside *every* managed space's sliding layer. The working technique (same family
   SketchyBar uses; implemented from scratch): create a private always-visible
   SkyLight space (`SLSSpaceCreate` + `SLSSpaceSetAbsoluteLevel` + `SLSShowSpaces`)
   and add the window to it with **`SLSAddWindowsToSpaces`** — after which the
   window belongs to no managed space and stays put. Empirically on macOS 26.3.1:
   `SLSSpaceAddWindowsAndRemoveFromSpaces` (both argument orders) and
   `SLSMoveWindowsToManagedSpace` do NOT move the window; only
   `SLSAddWindowsToSpaces` works. Verified via a probe checking
   `SLSCopySpacesForWindows` returns no managed space for the overlay window.
   All symbols resolved via dlsym with graceful degradation.

## Status / order of work

1. ✅ Research + spike (private API verified live)
2. ✅ Project scaffolding: `whichspace/` VS Code project, tasks, git in root
3. ✅ Implementation: all sources written
4. ✅ `WhichSpace.app` builds (clean compile) and runs stably (smoke-tested ~5 s, ~0.9 % CPU)
5. ⬜ User acceptance: watch the dots while switching Spaces; adjust size/colors/position to taste
6. ⬜ Enable Start at Login; first git commit

## Risks & edge cases

| Risk / case | Assessment | Handling |
|---|---|---|
| Private CGS API changes in an OS update | Low — survived macOS 15→26; Tahoe changes additive (verified) | Defensive parsing → overlay freezes/hides rather than crashing; timer keeps retrying |
| Fullscreen app active (no numbered space) | Certain to occur | `isFullscreen`: dots dim, status item shows ▣ |
| Multiple displays, "separate Spaces" ON | Only with >1 display | v1 tracks active-menu-bar display (verified call); v2: one overlay per screen |
| Space count changes at runtime | Normal | total re-read on every refresh; window resizes |
| Overlay overlaps content | Possible annoyance | Position menu (5 placements) + Hide Dots toggle |
| Fullscreen↔fullscreen switch misses notification | Documented AppKit gap | 1 s timer fallback |

## Key sources

- ✅ Local spikes, compiled & run 2026-07-05: [spike/](spike/) — the authoritative proof
- gechr/WhichSpace (Swift reference for API usage & triggers): https://github.com/gechr/WhichSpace
- CGS private headers: https://github.com/NUIKit/CGSInternal/blob/master/CGSSpace.h
- `activeSpaceDidChangeNotification`: https://developer.apple.com/documentation/appkit/nsworkspace/activespacedidchangenotification
- Fullscreen notification gap: https://github.com/shinypb/FullScreenDetector
