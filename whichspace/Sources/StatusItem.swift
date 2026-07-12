import AppKit
import ServiceManagement

final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let onSettingsChanged: () -> Void

    init(onSettingsChanged: @escaping () -> Void) {
        self.onSettingsChanged = onSettingsChanged
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        statusItem.button?.title = "–"
        statusItem.menu = buildMenu()
    }

    func update(_ info: SpaceInfo) {
        statusItem.button?.title = ""
        statusItem.button?.image = Self.circledImage(text: info.isFullscreen ? "▣" : "\(info.current)")
    }

    /// Circle outline with the given text centered inside, as a template image
    /// so the menu bar recolors it for light/dark appearance.
    private static func circledImage(text: String) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1))
            circle.lineWidth = 1.5
            NSColor.black.setStroke()
            circle.stroke()

            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: text.count > 1 ? 8 : 10, weight: .semibold),
                .foregroundColor: NSColor.black,
            ]
            let str = NSAttributedString(string: text, attributes: attrs)
            let s = str.size()
            str.draw(at: NSPoint(x: rect.midX - s.width / 2, y: rect.midY - s.height / 2))
            return true
        }
        image.isTemplate = true
        return image
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self

        let positionItem = NSMenuItem(title: "Position", action: nil, keyEquivalent: "")
        let positionMenu = NSMenu()
        positionMenu.delegate = self
        for position in OverlayPosition.allCases {
            let item = NSMenuItem(title: position.title, action: #selector(setPosition(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = position.rawValue
            positionMenu.addItem(item)
        }
        menu.addItem(positionItem)
        menu.setSubmenu(positionMenu, for: positionItem)

        let hideItem = NSMenuItem(title: "Hide Dots", action: #selector(toggleHidden(_:)), keyEquivalent: "")
        hideItem.target = self
        hideItem.tag = 1
        menu.addItem(hideItem)

        let loginItem = NSMenuItem(title: "Start at Login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        loginItem.target = self
        loginItem.tag = 2
        menu.addItem(loginItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit WhichSpace", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        for item in menu.items {
            if let raw = item.representedObject as? String {
                item.state = (raw == Settings.position.rawValue) ? .on : .off
            } else if item.tag == 1 {
                item.state = Settings.hidden ? .on : .off
            } else if item.tag == 2 {
                item.state = SMAppService.mainApp.status == .enabled ? .on : .off
            }
        }
    }

    @objc private func setPosition(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let position = OverlayPosition(rawValue: raw) else { return }
        Settings.position = position
        onSettingsChanged()
    }

    @objc private func toggleHidden(_ sender: NSMenuItem) {
        Settings.hidden.toggle()
        onSettingsChanged()
    }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            // Fails when not running from an installed .app bundle; harmless.
            NSLog("WhichSpace: login item toggle failed: \(error)")
        }
    }
}
