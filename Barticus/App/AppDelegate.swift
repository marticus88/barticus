import AppKit
import CoreGraphics

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setUpStatusItem()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(
            systemSymbolName: "square.grid.3x3.fill",
            accessibilityDescription: "Barticus"
        )

        let menu = NSMenu()

        let permissionItem = NSMenuItem(
            title: "Richiedi permesso Accessibilità",
            action: #selector(requestAccessibility),
            keyEquivalent: ""
        )
        permissionItem.target = self
        menu.addItem(permissionItem)

        let listItem = NSMenuItem(
            title: "Elenca icone rilevate",
            action: #selector(listMenuBarItems),
            keyEquivalent: ""
        )
        listItem.target = self
        menu.addItem(listItem)

        let testMoveItem = NSMenuItem(
            title: "Prova spostamento (spike)",
            action: #selector(testMoveFirstControlCenterItem),
            keyEquivalent: ""
        )
        testMoveItem.target = self
        menu.addItem(testMoveItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Esci da Barticus", action: #selector(quit), keyEquivalent: "q"))

        item.menu = menu
        statusItem = item
    }

    @objc private func requestAccessibility() {
        NSApp.activate(ignoringOtherApps: true)
        AccessibilityPermission.requestIfNeeded()
    }

    @objc private func listMenuBarItems() {
        if let raw = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: AnyObject]] {
            let dump = raw
                .filter { ($0[kCGWindowLayer as String] as? Int) == 25 }
                .prefix(3)
                .map { "\($0)" }
                .joined(separator: "\n\n")
            FileHandle.standardError.write("[Barticus][debug] raw layer-25 entries:\n\(dump)\n".data(using: .utf8)!)
        }

        let items = MenuBarItemEnumerator.currentItems()
        let granted = AccessibilityPermission.isGranted

        let body = items
            .map { "\($0.ownerName) — pid \($0.ownerPID) — x:\(Int($0.bounds.minX)) w:\(Int($0.bounds.width))" }
            .joined(separator: "\n")

        let alert = NSAlert()
        alert.messageText = "Icone rilevate (\(items.count)) — Accessibilità: \(granted ? "concesso" : "non concesso")"
        alert.informativeText = body.isEmpty ? "Nessuna icona rilevata." : body
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    @objc private func testMoveFirstControlCenterItem() {
        guard AccessibilityPermission.isGranted else {
            showAlert(title: "Permesso Accessibilità non concesso", body: "Concedilo prima dal menu.")
            return
        }

        let items = MenuBarItemEnumerator.currentItems().filter { $0.ownerName == "Centro di Controllo" }
        guard let target = items.first else {
            showAlert(title: "Nessuna icona di Centro di Controllo trovata", body: "")
            return
        }

        let before = "\(target.ownerName) — x attuale: \(Int(target.bounds.minX))"
        MenuBarItemMover.moveItem(target, toX: target.bounds.minX - 100)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            let after = MenuBarItemEnumerator.currentItems()
                .filter { $0.ownerName == "Centro di Controllo" }
                .map { "x:\(Int($0.bounds.minX))" }
                .joined(separator: ", ")
            self.showAlert(
                title: "Test spostamento eseguito",
                body: "Prima: \(before)\n\nDopo il tentativo (spostamento di -100pt), posizioni x rilevate:\n\(after)\n\nControlla anche visivamente la barra dei menu."
            )
        }
    }

    private func showAlert(title: String, body: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = body
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
