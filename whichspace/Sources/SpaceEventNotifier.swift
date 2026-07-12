import AppKit

/// Push notifications straight from the WindowServer via the private
/// SLSRegisterConnectionNotifyProc — fires the moment a space switch commits,
/// noticeably earlier than NSWorkspace.activeSpaceDidChangeNotification (which is
/// queued through AppKit). Event IDs (empirically established, same set the
/// MIT-licensed WhichSpace menu-bar app uses): 1329/1401 = active space changed,
/// 1400 = space transition starting.
///
/// Resolved via dlsym; if unavailable, the NSWorkspace observer + timer in
/// SpaceChangeTriggers still cover all updates, just with more latency.
enum SpaceEventNotifier {
    private typealias NotifyProc = @convention(c) (
        UInt32, UnsafeMutableRawPointer?, Int, UnsafeMutableRawPointer?, Int32
    ) -> Void
    private typealias RegisterFn = @convention(c) (
        Int32, NotifyProc, UInt32, UnsafeMutableRawPointer?
    ) -> Int32

    private static var onChange: (() -> Void)?

    static func start(onChange handler: @escaping () -> Void) {
        onChange = handler
        guard let handle = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY),
              let sym = dlsym(handle, "SLSRegisterConnectionNotifyProc") else {
            NSLog("WhichSpace: SLSRegisterConnectionNotifyProc unavailable; relying on NSWorkspace + timer")
            return
        }
        let register = unsafeBitCast(sym, to: RegisterFn.self)
        let conn = CGSMainConnectionID()

        // Callback arrives on an arbitrary thread — hop to main.
        let proc: NotifyProc = { _, _, _, _, _ in
            DispatchQueue.main.async { SpaceEventNotifier.onChange?() }
        }
        for event: UInt32 in [1329, 1400, 1401] {
            _ = register(conn, proc, event, nil)
        }
    }
}
