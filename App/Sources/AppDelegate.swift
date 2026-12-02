import AppKit
import SwiftUI
import ApplicationServices

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    static let bundleID = "com.schabbauer.AMSTextMate"
    /// Apps where the bar never appears by itself (his picks, 2 Dec 2026).
    static let stayAway: Set<String> = ["com.p5sys.jump.mac.viewer", "com.autodesk.fusion360", "com.apple.FinalCut", "com.apple.motionapp"]
    static let stayAwayNames = ["Jump Desktop", "Fusion", "Final Cut", "Motion"]

    private let proof = Proof()
    private let watcher = MouseWatcher()
    private let bar = BarPanel()
    private var hotKey: HotKey?
    private var window: NSWindow?
    private var trustTimer: Timer?
    /// Key presses older than this are our own ⌘C and must not close the bar.
    private var ignoreKeysBefore: TimeInterval = 0

    func applicationDidFinishLaunching(_ note: Notification) {
        proof.write("started \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?")")
        watcher.onMark = { [weak self] g, down, up in self?.marked(g, down: down, up: up) }
        watcher.onDismiss = { [weak self] why, time in
            guard let self else { return }
            if why == "key" && time <= self.ignoreKeysBefore { return }
            self.bar.hide()
        }
        hotKey = HotKey { [weak self] in self?.keyPressed() }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.bar.hide()
        }
        let hooks = DistributedNotificationCenter.default()
        hooks.addObserver(forName: .init("\(Self.bundleID).showSample"), object: nil, queue: .main) { [weak self] n in
            self?.showSample(dark: (n.object as? String) == "dark")
        }
        hooks.addObserver(forName: .init("\(Self.bundleID).readNow"), object: nil, queue: .main) { [weak self] _ in self?.keyPressed() }
        hooks.addObserver(forName: .init("\(Self.bundleID).showWindow"), object: nil, queue: .main) { [weak self] _ in self?.showWindow() }

        checkTrust(ask: true)
        trustTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.checkTrust(ask: false) }
        if !proof.trusted || !CommandLine.arguments.contains("--quiet") { showWindow() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    private func checkTrust(ask: Bool) {
        let ok = ask
            ? AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
            : AXIsProcessTrusted()
        if ok != proof.trusted {
            proof.trusted = ok
            proof.write("accessibility allowed: \(ok)")
        }
        if ok { watcher.start() } else { watcher.stop() }
    }

    private func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "AMS Text Mate"
            w.isReleasedWhenClosed = false
            w.contentViewController = NSHostingController(rootView: ProofView(proof: proof) { NSApp.terminate(nil) })
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }

    // MARK: Marked text

    private func rows(for r: Reading) -> [BarRow] {
        var out: [BarRow] = []
        if r.editable {
            out.append(BarRow(id: "uppercase", symbol: "characters.uppercase", word: "UPPER", group: 0))
            out.append(BarRow(id: "lowercase", symbol: "characters.lowercase", word: "lower", group: 0))
        }
        out.append(BarRow(id: "search", symbol: "magnifyingglass", word: "Search", group: 1))
        out.append(BarRow(id: "translate", symbol: "translate", word: "Translate", group: 1))
        out.append(BarRow(id: "paragon", symbol: "tray.and.arrow.down", word: "PARAGON", group: 3))
        out.append(BarRow(id: "calendar", symbol: "calendar.badge.plus", word: "Calendar", group: 3))
        return out
    }

    private func staysAway(_ app: NSRunningApplication) -> Bool {
        if app.bundleIdentifier == Bundle.main.bundleIdentifier { return true }
        if let id = app.bundleIdentifier, Self.stayAway.contains(id) { return true }
        let name = app.localizedName ?? ""
        return Self.stayAwayNames.contains { name.localizedCaseInsensitiveContains($0) }
    }

    private func pointerRect(down: NSPoint, up: NSPoint) -> CGRect {
        CGRect(x: min(down.x, up.x), y: min(down.y, up.y) - 9, width: max(abs(down.x - up.x), 1), height: abs(down.y - up.y) + 18)
    }

    private func read(pid: pid_t, bundle: String, always: Bool) -> (Reading?, String) {
        let ax = SelectionReader.readAX(pid: pid)
        if let r = ax.reading { return (r, "method=\(r.method) role=\(ax.role ?? "-") rect=\(r.rect == nil ? "pointer" : "ax") editable=\(r.editable)") }
        let miss = ax.miss ?? .unsupported
        var detail = "ax=\(miss.rawValue) role=\(ax.role ?? "-")"
        guard miss != .secure, always || SelectionReader.copyWorthTrying(miss: miss, role: ax.role) else { return (nil, detail) }
        let text = SelectionReader.readByCopy()
        ignoreKeysBefore = ProcessInfo.processInfo.systemUptime
        let how = SelectionReader.switchOn(pid: pid, bundle: bundle)
        detail += " copy=\(text == nil ? "empty" : "ok") switch=\(how)"
        guard let text else { return (nil, detail) }
        return (Reading(text: text, rect: nil, method: "copy", editable: false), "method=copy " + detail)
    }

    private func marked(_ gesture: MarkGesture, down: NSPoint, up: NSPoint) {
        guard proof.on, let app = NSWorkspace.shared.frontmostApplication, !staysAway(app) else { return }
        let bundle = app.bundleIdentifier ?? "?", name = app.localizedName ?? "?"
        if SelectionReader.secureTyping {
            proof.write("\(name) | \(bundle) | \(gesture.rawValue) | skipped: secure typing is on")
            return
        }
        let started = Date()
        let (reading, detail) = read(pid: app.processIdentifier, bundle: bundle, always: false)
        let ms = Int(Date().timeIntervalSince(started) * 1000)
        guard let reading else {
            proof.count(bundle: bundle, name: name, shown: false)
            proof.write("\(name) | \(bundle) | \(gesture.rawValue) | MISSED | \(detail) | \(ms) ms")
            return
        }
        // A rectangle far from the pointer is not the marked text (some apps answer with nonsense).
        var anchor = pointerRect(down: down, up: up)
        var from = "pointer"
        if let r = reading.rect, r.insetBy(dx: -90, dy: -90).contains(up) { anchor = r; from = "ax" }
        proof.count(bundle: bundle, name: name, shown: true)
        proof.write("\(name) | \(bundle) | \(gesture.rawValue) | SHOWN | \(detail) | chars=\(reading.text.count) | place=\(from) | \(ms) ms")
        show(reading, anchor: anchor)
    }

    private func keyPressed() {
        guard let app = NSWorkspace.shared.frontmostApplication, app.bundleIdentifier != Bundle.main.bundleIdentifier else { return }
        let bundle = app.bundleIdentifier ?? "?", name = app.localizedName ?? "?"
        if SelectionReader.secureTyping { proof.write("\(name) | \(bundle) | key | skipped: secure typing is on"); return }
        let (reading, detail) = read(pid: app.processIdentifier, bundle: bundle, always: true)
        let p = NSEvent.mouseLocation
        guard let reading else { proof.write("\(name) | \(bundle) | key | MISSED | \(detail)"); NSSound.beep(); return }
        proof.write("\(name) | \(bundle) | key | SHOWN | \(detail) | chars=\(reading.text.count)")
        show(reading, anchor: reading.rect ?? CGRect(x: p.x, y: p.y - 9, width: 1, height: 18))
    }

    private func show(_ reading: Reading, anchor: CGRect, appearance: NSAppearance? = nil) {
        let words = reading.text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "\n", with: " ")
        let note = "Proof · " + (words.count > 22 ? String(words.prefix(22)) + "…" : words)
        bar.show(rows: rows(for: reading), note: note, anchor: anchor, appearance: appearance) { [weak self] row in
            self?.proof.write("click | \(row.id)")
            self?.bar.hide()
        }
    }

    /// For looking at the bar without marking anything: `showSample` (object "dark" for night).
    private func showSample(dark: Bool) {
        let screen = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
        let anchor = CGRect(x: screen.midX - 110, y: screen.midY, width: 220, height: 18)
        show(Reading(text: "meet Karin on Thursday at 14:00", rect: anchor, method: "sample", editable: true), anchor: anchor,
             appearance: NSAppearance(named: dark ? .darkAqua : .aqua))
    }
}
