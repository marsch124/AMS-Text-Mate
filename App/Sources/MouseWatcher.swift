import AppKit
import TextMateCore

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

    /// Text was probably marked with the keyboard: Shift was let go after Shift + arrow keys.
    var onKeyMark: (() -> Void)?
    /// What this key is to the list while it shows (a letter, a number, Escape), or nil.
    var keysTaken: (UInt16) -> ListKeys.Kind? = { _ in nil }

    private var monitors: [Any] = []
    private var shiftMarking = false
    /// Arrow keys, Home, End, Page Up, Page Down.
    private static let moveKeys: Set<UInt16> = [123, 124, 125, 126, 115, 119, 116, 121]
    private var downPoint = NSPoint.zero
    private var farthest: CGFloat = 0
    private var round = 0

    func start() {
        guard monitors.isEmpty else { return }
        let mouse: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .rightMouseDown, .otherMouseDown, .scrollWheel]
        if let m = NSEvent.addGlobalMonitorForEvents(matching: mouse, handler: { [weak self] e in self?.handle(e) }) { monitors.append(m) }
        if let k = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .flagsChanged], handler: { [weak self] e in self?.key(e) }) { monitors.append(k) }
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors = []
    }

    private func key(_ e: NSEvent) {
        if e.type == .keyDown {
            // Option + a line's letter, Control + Option + its number, or Escape, while the list is up belong
            // to the list (they pick a line or close it). A plain letter or number is typing: it closes the
            // list like any other key.
            let held = e.modifierFlags
            if ListKeys.belongsToList(keysTaken(e.keyCode),
                                      option: held.contains(.option), command: held.contains(.command),
                                      control: held.contains(.control), shift: held.contains(.shift)) { return }
            onDismiss?("key", e.timestamp)
            if e.modifierFlags.contains(.shift) && Self.moveKeys.contains(e.keyCode) { shiftMarking = true }
            else if !e.modifierFlags.contains(.shift) { shiftMarking = false }
            return
        }
        // Shift let go after Shift + arrows: the marking is finished.
        guard shiftMarking, !e.modifierFlags.contains(.shift) else { return }
        shiftMarking = false
        round += 1
        let mine = round
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, self.round == mine else { return }
            self.onKeyMark?()
        }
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
