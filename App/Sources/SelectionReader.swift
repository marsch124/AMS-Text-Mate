import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// What was read from the app in front: the marked text and, when the app tells it, where it is on screen.
struct Reading {
    var text: String
    /// The marked text's place in AppKit screen coordinates (origin bottom-left). Nil = the app did not say.
    var rect: CGRect?
    /// How it was read: "ax", "ax-marker", "ax-parent" or "copy". Only for the diary.
    var method: String
    /// True when the text sits in a place one can type.
    var editable: Bool
}

/// Why nothing was read. Only for the diary and for the choice "try a copy or not".
enum ReadMiss: String {
    case secure          // a password field, or the Mac's secure typing is on
    case noFocus         // the app names no element in focus (typical: Electron before it is switched on)
    case noSelection     // a text field answered, and nothing is marked in it
    case unsupported     // the element in focus has no notion of marked text
}

enum SelectionReader {
    private static let systemWide: AXUIElement = {
        let e = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(e, 0.3)
        return e
    }()

    /// Apps already told to open up their accessibility tree (Electron, Chromium), by process number.
    private static var switchedOn: [pid_t: String] = [:]

    // MARK: Accessibility

    static func string(_ el: AXUIElement, _ name: String) -> String? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, name as CFString, &v) == .success else { return nil }
        return v as? String
    }

    static func element(_ el: AXUIElement, _ name: String) -> AXUIElement? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, name as CFString, &v) == .success, let v,
              CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement)
    }

    static func focused(pid: pid_t) -> AXUIElement? {
        if let e = element(systemWide, kAXFocusedUIElementAttribute as String) { return e }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.3)
        return element(app, kAXFocusedUIElementAttribute as String)
    }

    private static func settable(_ el: AXUIElement, _ name: String) -> Bool {
        var b: DarwinBoolean = false
        return AXUIElementIsAttributeSettable(el, name as CFString, &b) == .success && b.boolValue
    }

    /// The Mac's rectangles count from the top-left of the first screen; AppKit counts from its bottom-left.
    static func flipped(_ r: CGRect) -> CGRect? {
        guard let first = NSScreen.screens.first, r.width > 0, r.height > 0, r.width < 20_000, r.height < 20_000 else { return nil }
        let out = CGRect(x: r.minX, y: first.frame.height - r.minY - r.height, width: r.width, height: r.height)
        return NSScreen.screens.contains { $0.frame.insetBy(dx: -4, dy: -4).intersects(out) } ? out : nil
    }

    private static func rectValue(_ v: CFTypeRef?) -> CGRect? {
        guard let v, CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var r = CGRect.zero
        guard AXValueGetValue(v as! AXValue, .cgRect, &r) else { return nil }
        return flipped(r)
    }

    /// The plain way: "selected text" and "bounds for range".
    private static func plain(_ el: AXUIElement) -> (text: String?, answered: Bool, rect: CGRect?) {
        var v: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(el, kAXSelectedTextAttribute as CFString, &v)
        guard err == .success else { return (nil, false, nil) }
        guard let s = v as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return (nil, true, nil) }
        var range: CFTypeRef?, bounds: CFTypeRef?
        var rect: CGRect?
        if AXUIElementCopyAttributeValue(el, kAXSelectedTextRangeAttribute as CFString, &range) == .success, let range,
           AXUIElementCopyParameterizedAttributeValue(el, kAXBoundsForRangeParameterizedAttribute as CFString, range, &bounds) == .success {
            rect = rectValue(bounds)
        }
        return (s, true, rect)
    }

    /// The web way (Safari, Mail, Chromium): text markers.
    private static func markers(_ el: AXUIElement) -> (text: String?, answered: Bool, rect: CGRect?) {
        var range: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, "AXSelectedTextMarkerRange" as CFString, &range) == .success, let range else {
            return (nil, false, nil)
        }
        var sv: CFTypeRef?, bv: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(el, "AXStringForTextMarkerRange" as CFString, range, &sv) == .success,
              let s = sv as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return (nil, true, nil) }
        var rect: CGRect?
        if AXUIElementCopyParameterizedAttributeValue(el, "AXBoundsForTextMarkerRange" as CFString, range, &bv) == .success {
            rect = rectValue(bv)
        }
        return (s, true, rect)
    }

    /// Reads the marked text through the Mac's accessibility. `role` comes back for the diary.
    static func readAX(pid: pid_t) -> (reading: Reading?, miss: ReadMiss?, role: String?) {
        guard let el = focused(pid: pid) else { return (nil, .noFocus, nil) }
        AXUIElementSetMessagingTimeout(el, 0.3)
        let role = string(el, kAXRoleAttribute as String)
        if string(el, kAXSubroleAttribute as String) == (kAXSecureTextFieldSubrole as String) { return (nil, .secure, role) }
        let typing = role == (kAXTextFieldRole as String) || role == (kAXTextAreaRole as String) || role == (kAXComboBoxRole as String)
        let editable = typing || settable(el, kAXSelectedTextAttribute as String)

        let p = plain(el)
        if let t = p.text { return (Reading(text: t, rect: p.rect, method: "ax", editable: editable), nil, role) }
        let m = markers(el)
        if let t = m.text { return (Reading(text: t, rect: m.rect, method: "ax-marker", editable: editable), nil, role) }

        // The focus can be a small thing inside a web page; the page itself knows the marked text.
        var up = el
        for _ in 0..<8 {
            guard let parent = element(up, kAXParentAttribute as String) else { break }
            up = parent
            guard string(up, kAXRoleAttribute as String) == "AXWebArea" else { continue }
            let pm = markers(up)
            if let t = pm.text { return (Reading(text: t, rect: pm.rect, method: "ax-parent", editable: editable), nil, role) }
            let pp = plain(up)
            if let t = pp.text { return (Reading(text: t, rect: pp.rect, method: "ax-parent", editable: editable), nil, role) }
            break
        }
        if typing && (p.answered || m.answered) { return (nil, .noSelection, role) }
        return (nil, (p.answered || m.answered) ? .noSelection : .unsupported, role)
    }

    /// Roles where "nothing marked" from accessibility cannot be trusted, so a copy is worth a try.
    static func copyWorthTrying(miss: ReadMiss, role: String?) -> Bool {
        switch miss {
        case .secure: return false
        case .noFocus: return true
        case .noSelection, .unsupported:
            guard let role else { return true }
            if miss == .noSelection && (role == (kAXTextFieldRole as String) || role == (kAXTextAreaRole as String)) { return false }
            return ["AXWebArea", "AXGroup", "AXWindow", "AXScrollArea", "AXStaticText", "AXUnknown", "AXApplication", "AXTextArea", "AXTextField"].contains(role)
        }
    }

    /// Electron and Chromium keep their accessibility tree shut until asked. Takes effect from the next marking.
    /// Chromium browsers only open up with the stronger switch; it is never set on other apps (it disturbs window movers).
    private static let chromium = ["com.google.Chrome", "com.brave.Browser", "com.microsoft.edgemac", "company.thebrowser.Browser", "com.vivaldi.Vivaldi", "org.chromium.Chromium"]

    @discardableResult
    static func switchOn(pid: pid_t, bundle: String) -> String {
        if let done = switchedOn[pid] { return done }
        let app = AXUIElementCreateApplication(pid)
        var how = "none"
        if AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue) == .success {
            how = "manual"
        } else if chromium.contains(where: { bundle.hasPrefix($0) }),
                  AXUIElementSetAttributeValue(app, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue) == .success {
            how = "enhanced"
        }
        switchedOn[pid] = how
        return how
    }

    // MARK: Copy, as the last way

    typealias Snapshot = [[(NSPasteboard.PasteboardType, Data)]]

    /// Everything on the clipboard, to put back later.
    static func snapshot(_ pb: NSPasteboard) -> Snapshot {
        (pb.pasteboardItems ?? []).map { item in item.types.compactMap { t in item.data(forType: t).map { (t, $0) } } }
    }

    static func restore(_ saved: Snapshot, to pb: NSPasteboard) {
        pb.clearContents()
        guard !saved.isEmpty else { return }
        pb.writeObjects(saved.map { pairs -> NSPasteboardItem in
            let item = NSPasteboardItem()
            for (t, d) in pairs { item.setData(d, forType: t) }
            return item
        })
    }

    /// Presses ⌘ and one key for the app in front, whatever keys the user is holding.
    static func press(_ key: CGKeyCode) {
        let source = CGEventSource(stateID: .privateState)
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down)
            e?.flags = .maskCommand
            e?.post(tap: .cgAnnotatedSessionEventTap)
        }
    }

    /// Presses ⌘C for the app in front, reads what landed on the clipboard, and puts the old clipboard back.
    static func readByCopy() -> String? {
        let pb = NSPasteboard.general
        let saved = snapshot(pb)
        let before = pb.changeCount
        press(CGKeyCode(kVK_ANSI_C))
        let until = Date().addingTimeInterval(0.3)
        while pb.changeCount == before && Date() < until { usleep(10_000) }
        guard pb.changeCount != before else { return nil }
        usleep(25_000)
        let text = pb.string(forType: .string)
        restore(saved, to: pb)
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return text
    }

    static var secureTyping: Bool { IsSecureEventInputEnabled() }
}
