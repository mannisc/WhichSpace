import AppKit

/// Fires `onChange` when the active Space may have changed.
/// Primary: NSWorkspace's own notificationCenter (NOT NotificationCenter.default —
/// workspace notifications never arrive there). Fallback: a 1 s timer, covering the
/// documented gap where no notification fires when switching between two
/// fullscreen apps, and catching Space add/remove.
final class SpaceChangeTriggers {
    private var workspaceObserver: NSObjectProtocol?
    private var screenObserver: NSObjectProtocol?
    private var timer: Timer?

    init(onChange: @escaping () -> Void) {
        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil, queue: .main) { _ in onChange() }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main) { _ in onChange() }

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in onChange() }
    }

    deinit {
        if let workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
        }
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        timer?.invalidate()
    }
}
