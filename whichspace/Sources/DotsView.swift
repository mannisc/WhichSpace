import AppKit

final class DotsView: NSView {
    var info: SpaceInfo? {
        didSet {
            guard let info else {
                needsDisplay = true
                return
            }
            if oldValue == nil {
                // First update: no glide, place the highlight directly.
                displayedPosition = CGFloat(max(info.current, 1))
                needsDisplay = true
            } else if !info.isFullscreen {
                animateHighlight(to: CGFloat(info.current))
            } else {
                needsDisplay = true
            }
        }
    }

    /// 1-based highlight position in dot units; fractional while gliding
    /// between dots so the indicator visibly travels in the swipe direction.
    private var displayedPosition: CGFloat = 1
    private var animationTimer: Timer?

    static let dotSpacing: CGFloat = 16
    static let padding: CGFloat = 14
    static let pillHeight: CGFloat = 20

    static func size(forTotal total: Int) -> NSSize {
        NSSize(width: padding * 2 + CGFloat(max(total, 1) - 1) * dotSpacing,
               height: pillHeight)
    }

    private func animateHighlight(to target: CGFloat) {
        animationTimer?.invalidate()
        guard abs(target - displayedPosition) > 0.001 else {
            needsDisplay = true
            return
        }
        let start = displayedPosition
        let startTime = CACurrentMediaTime()
        let duration = 0.25
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            let progress = min(1, (CACurrentMediaTime() - startTime) / duration)
            let eased = 1 - pow(1 - progress, 3) // ease-out cubic
            self.displayedPosition = start + (target - start) * eased
            self.needsDisplay = true
            if progress >= 1 { timer.invalidate() }
        }
        animationTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let info, info.total > 0 else { return }

        let pill = NSBezierPath(roundedRect: bounds,
                                xRadius: bounds.height / 2,
                                yRadius: bounds.height / 2)
        NSColor.black.withAlphaComponent(0.15).setFill()
        pill.fill()

        let cy = bounds.midY
        for i in 1...info.total {
            let cx = Self.padding + CGFloat(i - 1) * Self.dotSpacing
            NSColor.white.withAlphaComponent(0.35).setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - 3, y: cy - 3, width: 6, height: 6)).fill()
        }

        if !info.isFullscreen {
            let clamped = min(max(displayedPosition, 1), CGFloat(info.total))
            let cx = Self.padding + (clamped - 1) * Self.dotSpacing
            let radius: CGFloat = 4.5
            NSColor.white.withAlphaComponent(0.9).setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - radius, y: cy - radius,
                                        width: radius * 2, height: radius * 2)).fill()
        }
    }
}
