import AppKit

/// Pins a window outside the managed-space layer so it stays visually stationary
/// during the Space-switch slide animation. Technique: create a private SkyLight
/// space (always visible, not one of Mission Control's managed spaces) and add the
/// window to it via SLSAddWindowsToSpaces — the window then no longer belongs to
/// any managed space, so it doesn't participate in the slide.
///
/// Note: the window must NOT have .canJoinAllSpaces — that sets the WindowServer
/// sticky tag, which renders the window inside every managed space's sliding layer.
///
/// All calls are private SkyLight API resolved at runtime via dlsym — if anything
/// is missing (future macOS change), pinning silently degrades: the window stays
/// on its original space and slides like a normal overlay.
enum SpacePinner {
    private typealias SpaceCreateFn = @convention(c) (Int32, UInt64, UInt64) -> UInt64
    private typealias SpaceSetAbsoluteLevelFn = @convention(c) (Int32, UInt64, Int32) -> Int32
    private typealias ShowSpacesFn = @convention(c) (Int32, CFArray) -> Void
    private typealias AddWindowsToSpacesFn = @convention(c) (Int32, CFArray, CFArray) -> Void
    private typealias OrderWindowFn = @convention(c) (Int32, UInt32, Int32, UInt32) -> Int32

    private static var cachedSpaceID: UInt64 = 0

    @discardableResult
    static func pin(window: NSWindow) -> Bool {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY),
              let createSym = dlsym(handle, "SLSSpaceCreate"),
              let levelSym = dlsym(handle, "SLSSpaceSetAbsoluteLevel"),
              let showSym = dlsym(handle, "SLSShowSpaces"),
              let addSym = dlsym(handle, "SLSAddWindowsToSpaces") else {
            NSLog("WhichSpace: SkyLight space-pinning API unavailable; overlay will slide with space switches")
            return false
        }

        let conn = CGSMainConnectionID()
        if cachedSpaceID == 0 {
            cachedSpaceID = unsafeBitCast(createSym, to: SpaceCreateFn.self)(conn, 1, 0)
            guard cachedSpaceID != 0 else {
                NSLog("WhichSpace: SLSSpaceCreate failed; overlay will slide with space switches")
                return false
            }
            _ = unsafeBitCast(levelSym, to: SpaceSetAbsoluteLevelFn.self)(conn, cachedSpaceID, 0)
            unsafeBitCast(showSym, to: ShowSpacesFn.self)(conn, [NSNumber(value: cachedSpaceID)] as CFArray)
        }

        let wid = UInt32(window.windowNumber)
        unsafeBitCast(addSym, to: AddWindowsToSpacesFn.self)(
            conn,
            [NSNumber(value: wid)] as CFArray,
            [NSNumber(value: cachedSpaceID)] as CFArray
        )
        if let orderSym = dlsym(handle, "SLSOrderWindow") {
            _ = unsafeBitCast(orderSym, to: OrderWindowFn.self)(conn, wid, 1, 0) // 1 = order above
        }
        return true
    }
}
