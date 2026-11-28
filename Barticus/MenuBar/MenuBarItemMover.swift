import CoreGraphics

/// There is no public API to reorder another process's status item — this
/// synthesizes the exact same mouse-down → drag → mouse-up sequence a user
/// performs by hand, injected at the system HID event tap so the menu bar
/// treats it as a real drag. Requires Accessibility permission; this is a
/// first spike to see whether Apple's own Control Center items respond to it
/// the same way a regular NSStatusItem does.
enum MenuBarItemMover {
    static func moveItem(_ item: MenuBarItemInfo, toX destinationX: CGFloat) {
        let sourcePoint = CGPoint(x: item.bounds.midX, y: item.bounds.midY)
        let destinationPoint = CGPoint(x: destinationX, y: item.bounds.midY)

        post(.leftMouseDown, at: sourcePoint)
        usleep(20_000)

        let steps = 12
        for step in 1...steps {
            let t = CGFloat(step) / CGFloat(steps)
            let point = CGPoint(
                x: sourcePoint.x + (destinationPoint.x - sourcePoint.x) * t,
                y: sourcePoint.y
            )
            post(.leftMouseDragged, at: point)
            usleep(15_000)
        }

        post(.leftMouseUp, at: destinationPoint)
    }

    private static func post(_ type: CGEventType, at point: CGPoint) {
        let source = CGEventSource(stateID: .hidSystemState)
        guard let event = CGEvent(
            mouseEventSource: source,
            mouseType: type,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return }
        // Reordering a menu bar icon by hand requires holding Cmd while
        // dragging — without this flag the OS treats the mouse-down as a
        // plain click (opening whatever panel that icon controls) instead of
        // starting a drag-to-reorder gesture.
        event.flags = .maskCommand
        event.post(tap: .cghidEventTap)
    }
}
