import ApplicationServices

/// Every item-moving operation in Barticus goes through synthetic CGEvents
/// (there's no public API to reorder another app's status item), which only
/// work once the user has granted Accessibility permission in System
/// Settings. There's no Info.plist usage string for this one — it's a TCC
/// service the user enables from a system-owned list, only triggered by this
/// prompt.
enum AccessibilityPermission {
    static var isGranted: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the system prompt (once per install, roughly) directing the user
    /// to System Settings > Privacy & Security > Accessibility.
    static func requestIfNeeded() {
        let promptKey = kAXTrustedCheckOptionPrompt.takeRetainedValue() as String
        let options: NSDictionary = [promptKey: true]
        _ = AXIsProcessTrustedWithOptions(options)
    }
}
