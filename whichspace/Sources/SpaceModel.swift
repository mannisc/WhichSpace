import Foundation

struct SpaceInfo: Equatable {
    /// 1-based index among user (non-fullscreen) spaces; 0 when a fullscreen space is active.
    let current: Int
    let total: Int
    let isFullscreen: Bool
}

/// Queries the WindowServer for the active display's Space layout.
/// Fullscreen-app spaces carry a "TileLayoutManager" key and are unnumbered in
/// Mission Control, so they are excluded from the dot count.
func querySpaceInfo() -> SpaceInfo? {
    let conn = CGSMainConnectionID()
    guard let displays = CGSCopyManagedDisplaySpaces(conn)?.takeRetainedValue() as? [[String: Any]],
          !displays.isEmpty else { return nil }

    var display = displays[0]
    if displays.count > 1,
       let activeUnmanaged: Unmanaged<CFString> = CGSCopyActiveMenuBarDisplayIdentifier(conn) {
        let activeID = activeUnmanaged.takeRetainedValue() as String
        if let match = displays.first(where: { ($0["Display Identifier"] as? String) == activeID }) {
            display = match
        }
    }

    guard let currentID = (display["Current Space"] as? [String: Any])?["ManagedSpaceID"] as? Int,
          let spaces = display["Spaces"] as? [[String: Any]] else { return nil }

    let userSpaceIDs = spaces
        .filter { $0["TileLayoutManager"] == nil }
        .compactMap { $0["ManagedSpaceID"] as? Int }
    guard !userSpaceIDs.isEmpty else { return nil }

    if let index = userSpaceIDs.firstIndex(of: currentID) {
        return SpaceInfo(current: index + 1, total: userSpaceIDs.count, isFullscreen: false)
    }
    return SpaceInfo(current: 0, total: userSpaceIDs.count, isFullscreen: true)
}
