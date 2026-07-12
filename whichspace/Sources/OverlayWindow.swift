import AppKit

final class OverlayController {
    private let window: NSWindow
    private let dotsView = DotsView()

    init() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: DotsView.pillHeight),
                          styleMask: .borderless,
                          backing: .buffered,
                          defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .popUpMenu
        window.ignoresMouseEvents = true
        // No .canJoinAllSpaces: its sticky tag makes the WindowServer render the window
        // inside every managed space's layer, which slides during space switches.
        // Cross-space visibility comes from SpacePinner's always-visible private space.
        window.collectionBehavior = [.stationary, .ignoresCycle]
        window.isReleasedWhenClosed = false
        window.contentView = dotsView
    }

    func update(_ info: SpaceInfo) {
        var frame = window.frame
        frame.size = DotsView.size(forTotal: info.total)
        window.setFrame(frame, display: false)
        reposition()
        dotsView.info = info
        if Settings.hidden {
            if window.isVisible { window.orderOut(nil) }
        } else if !window.isVisible {
            window.orderFrontRegardless()
            // Re-pin after every (re)show: ordering into the WindowServer can put the
            // window back onto a managed space, which slides during space switches.
            SpacePinner.pin(window: window)
        }
    }

    func reposition() {
        guard let screen = NSScreen.main else { return }
        let area = screen.visibleFrame
        let size = window.frame.size
        let margin: CGFloat = 16
        let origin: NSPoint
        switch Settings.position {
        case .bottomCenter:
            origin = NSPoint(x: area.midX - size.width / 2, y: area.minY + margin)
        case .bottomLeft:
            origin = NSPoint(x: area.minX + margin, y: area.minY + margin)
        case .bottomRight:
            origin = NSPoint(x: area.maxX - size.width - margin, y: area.minY + margin)
        case .topLeft:
            origin = NSPoint(x: area.minX + margin, y: area.maxY - size.height - margin)
        case .topRight:
            origin = NSPoint(x: area.maxX - size.width - margin, y: area.maxY - size.height - margin)
        }
        window.setFrameOrigin(origin)
    }
}
