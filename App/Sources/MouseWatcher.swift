import AppKit

/// How text was marked with the mouse.
enum MarkGesture: String {
    case drag, doubleClick, tripleClick, shiftClick
}

/// Watches the mouse in every app (needs no permission of its own) and says when text was probably marked.
final class MouseWatcher {
    /// Text was probably marked: the gesture, where the button went down and where it came up (AppKit screen points).
    var onMark: ((MarkGesture, NSPoint, NSPoint) -> Void)?
    /// Something happened that closes the bar: a click elsewhere, a key, scrolling.
    var onDismiss: ((String, TimeInterval) -> Void)?

    private var monitors: [Any] = []
    private var downPoint = NSPoint.zero
    private var farthest: CGFloat = 0
    private var round = 0

    func start() {
        guard monitors.isEmpty else { return }
        let mouse: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .rightMouseDown, .otherMouseDown, .scrollWheel]
        if let m = NSEvent.addGlobalMonitorForEvents(matching: mouse, handler: { [weak self] e in self?.handle(e) }) { monitors.append(m) }
        if let k = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown], handler: { [weak self] e in self?.onDismiss?("key", e.timestamp) }) { monitors.append(k) }
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors = []
    }

    private func handle(_ e: NSEvent) {
        switch e.type {
        case .leftMouseDown:
            round += 1
            downPoint = NSEvent.mouseLocation
            farthest = 0
            onDismiss?("click", e.timestamp)
        case .leftMouseDragged:
            let p = NSEvent.mouseLocation
            farthest = max(farthest, hypot(p.x - downPoint.x, p.y - downPoint.y))
        case .leftMouseUp:
            let up = NSEvent.mouseLocation
            var gesture: MarkGesture?
            if farthest > 5 { gesture = .drag }
            else if e.clickCount == 2 { gesture = .doubleClick }
            else if e.clickCount >= 3 { gesture = .tripleClick }
            else if e.modifierFlags.contains(.shift) { gesture = .shiftClick }
            guard let gesture else { return }
            // Holding ⌘ while marking keeps the bar away this one time.
            if e.modifierFlags.contains(.command) { return }
            let mine = round, down = downPoint
            // The app in front needs a moment to settle its selection; a double-click a little longer.
            let wait = gesture == .drag ? 0.09 : 0.14
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                guard let self, self.round == mine else { return }
                self.onMark?(gesture, down, up)
            }
        case .rightMouseDown, .otherMouseDown:
            onDismiss?("click", e.timestamp)
        case .scrollWheel:
            if abs(e.scrollingDeltaY) > 2 || abs(e.scrollingDeltaX) > 2 { onDismiss?("scroll", e.timestamp) }
        default: break
        }
    }
}
