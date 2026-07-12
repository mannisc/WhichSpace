import Foundation

enum OverlayPosition: String, CaseIterable {
    case bottomCenter, bottomLeft, bottomRight, topLeft, topRight

    var title: String {
        switch self {
        case .bottomCenter: return "Bottom Center"
        case .bottomLeft: return "Bottom Left"
        case .bottomRight: return "Bottom Right"
        case .topLeft: return "Top Left"
        case .topRight: return "Top Right"
        }
    }
}

enum Settings {
    static var position: OverlayPosition {
        get { OverlayPosition(rawValue: UserDefaults.standard.string(forKey: "overlayPosition") ?? "") ?? .bottomCenter }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "overlayPosition") }
    }

    static var hidden: Bool {
        get { UserDefaults.standard.bool(forKey: "dotsHidden") }
        set { UserDefaults.standard.set(newValue, forKey: "dotsHidden") }
    }
}
