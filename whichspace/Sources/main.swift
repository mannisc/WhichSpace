import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var overlay: OverlayController!
    private var statusItemController: StatusItemController!
    private var triggers: SpaceChangeTriggers!
    private var lastInfo: SpaceInfo?

    func applicationDidFinishLaunching(_ notification: Notification) {
        overlay = OverlayController()
        statusItemController = StatusItemController { [weak self] in
            self?.refresh(force: true)
        }
        triggers = SpaceChangeTriggers { [weak self] in
            self?.refresh()
        }
        SpaceEventNotifier.start { [weak self] in
            self?.refresh()
        }
        refresh(force: true)
    }

    private func refresh(force: Bool = false) {
        guard let info = querySpaceInfo() else { return }
        if !force && info == lastInfo { return }
        lastInfo = info
        overlay.update(info)
        statusItemController.update(info)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
