# WhichSpace

A tiny macOS overlay app that shows Android-style dots in a small, transparent,
click-through, always-on-top window, indicating which Space (virtual desktop)
is currently active.

Built in Swift with plain `swiftc` — no Xcode project needed.

## Features

- Small pill of dots overlaid on screen, current Space highlighted
- Follows Space switches live (NSWorkspace notifications + timer fallback)
- Dims when a fullscreen Space is active
- Menu-bar item with position, hide, and "Start at Login" options
- Click-through, always-on-top, visible on all Spaces

## Building

Open [`whichspace/`](whichspace/) in VS Code and run the **Build** task
(⇧⌘B), or from that directory:

```sh
./build.sh
```

This produces `WhichSpace.app`, ad-hoc codesigned and ready to run.

## How it works

Space info comes from the private `CGSCopyManagedDisplaySpaces` API (see
[spike/](spike/) for the verified proof-of-concept). Everything else — the
transparent overlay window, custom drawing, notifications, and the menu-bar
item — uses public AppKit.

See [PLAN.md](PLAN.md) for the full implementation plan and design notes.

## Credits

Inspired by [gechr/WhichSpace](https://github.com/gechr/WhichSpace).
