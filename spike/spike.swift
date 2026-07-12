import Foundation

let conn = CGSMainConnectionID()
guard let displays = CGSCopyManagedDisplaySpaces(conn).takeRetainedValue() as? [[String: Any]] else {
    print("FAILED to read display spaces")
    exit(1)
}
let activeDisplay = CGSCopyActiveMenuBarDisplayIdentifier(conn).takeRetainedValue() as String
print("Active display: \(activeDisplay)")

for d in displays {
    let displayID = d["Display Identifier"] as? String ?? "?"
    let currentID = (d["Current Space"] as? [String: Any])?["ManagedSpaceID"] as? Int ?? -1
    let spaces = d["Spaces"] as? [[String: Any]] ?? []
    let userSpaces = spaces.filter { $0["TileLayoutManager"] == nil }
    let ids = userSpaces.compactMap { $0["ManagedSpaceID"] as? Int }
    let index = ids.firstIndex(of: currentID).map { $0 + 1 } ?? -1
    print("Display \(displayID): Space \(index) of \(ids.count)  (current id \(currentID), fullscreen spaces: \(spaces.count - userSpaces.count))")
}
