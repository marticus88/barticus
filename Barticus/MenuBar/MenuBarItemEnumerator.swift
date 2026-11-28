import CoreGraphics

struct MenuBarItemInfo {
    let windowID: CGWindowID
    let ownerPID: pid_t
    let ownerName: String
    let bounds: CGRect
}

/// Lists the menu bar items currently on screen via CGWindowListCopyWindowInfo
/// — a public, no-permission-required API. Each NSStatusItem (ours and every
/// other app's) shows up as its own on-screen window at layer 25
/// (NSWindow.Level.statusBar's raw value), which is what distinguishes them
/// from ordinary app windows.
enum MenuBarItemEnumerator {
    private static let statusBarWindowLayer = 25
    // A real status item is exactly as tall as the menu bar itself. Anything
    // taller belongs to some other app's own window that merely happens to
    // sit at the same window level — Nookticus's own notch panel included,
    // confirmed by testing: it showed up here at its full 700×210 size before
    // this filter existed.
    private static let maxReasonableHeight: CGFloat = 40

    static func currentItems() -> [MenuBarItemInfo] {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: AnyObject]] else {
            return []
        }

        return list.compactMap { info in
            guard let layer = info[kCGWindowLayer as String] as? Int, layer == statusBarWindowLayer,
                  let pid = info[kCGWindowOwnerPID as String] as? Int32,
                  let ownerName = info[kCGWindowOwnerName as String] as? String,
                  let boundsDict = info[kCGWindowBounds as String] as? [String: CGFloat],
                  let windowNumber = info[kCGWindowNumber as String] as? Int
            else { return nil }

            let bounds = CGRect(
                x: boundsDict["X"] ?? 0,
                y: boundsDict["Y"] ?? 0,
                width: boundsDict["Width"] ?? 0,
                height: boundsDict["Height"] ?? 0
            )
            guard bounds.height <= maxReasonableHeight else { return nil }

            return MenuBarItemInfo(
                windowID: CGWindowID(windowNumber),
                ownerPID: pid,
                ownerName: ownerName,
                bounds: bounds
            )
        }
        .sorted { $0.bounds.minX < $1.bounds.minX }
    }
}
