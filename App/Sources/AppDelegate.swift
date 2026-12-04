import AppKit
import SwiftUI
import ApplicationServices
import TextMateCore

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

    private let model = AppModel.shared
    private let watcher = MouseWatcher()
    private lazy var bar = BarController(model: model)
    private var hotKey: HotKey?
    private var trustTimer: Timer?
    private var stage: NSWindow?

    func applicationDidFinishLaunching(_ note: Notification) {
        if !AppModel.isDemo {
            if KeeperJob.mustQuitForEarlierCopy() { NSApp.terminate(nil); return }
            if Keeper.handsOver(wanted: KeeperJob.wanted, openedByKeeper: KeeperJob.openedByKeeper,
                                plain: KeeperJob.plain, inApplications: KeeperJob.inApplications),
               KeeperJob.handOver() { NSApp.terminate(nil); return }
            if KeeperJob.wanted && KeeperJob.inApplications { _ = KeeperJob.writeFile() }
        }
        model.log("started \(AppModel.version) (\(AppModel.build))\(KeeperJob.openedByKeeper ? " · opened by the keeper" : "")")

        watcher.onMark = { [weak self] g, down, up in self?.marked(g, down: down, up: up) }
        watcher.onKeyMark = { [weak self] in self?.keyMarked() }
        watcher.keysTaken = { [weak self] code in self?.bar.takes(code) ?? false }
        watcher.onDismiss = { [weak self] why, time in
            guard let self else { return }
            if why == "key" && time <= self.bar.ignoreKeysBefore { return }
            self.bar.hide()
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.bar.hide()
        }
        let hooks = DistributedNotificationCenter.default()
        let prefix = AppModel.isDemo ? "\(Self.bundleID).demo" : Self.bundleID
        func hook(_ name: String, _ run: @escaping (String) -> Void) {
            hooks.addObserver(forName: .init("\(prefix).\(name)"), object: nil, queue: .main) { n in run((n.object as? String) ?? "") }
        }
        hook("stage") { [weak self] what in self?.showStage(what) }
        hook("tap") { [weak self] id in self?.bar.act(id: id) }
        hook("number") { [weak self] n in if let i = Int(n) { self?.bar.pick(number: i) } else { self?.bar.pick(letter: n.uppercased()) } }
        hook("settings") { [weak self] page in guard let self else { return }; SettingsWindowController.show(model: self.model, page: page.isEmpty ? nil : page) }
        hook("hide") { [weak self] _ in self?.bar.hide(); self?.stage?.orderOut(nil) }
        hook("readNow") { [weak self] _ in self?.keyPressed() }

        guard !AppModel.isDemo else {
            model.trusted = true
            if CommandLine.arguments.contains("-night") { NSApp.appearance = NSAppearance(named: .darkAqua) }
            return
        }
        hotKey = HotKey { [weak self] in self?.keyPressed() }
        checkTrust(ask: true)
        trustTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.checkTrust(ask: false) }
        // Opened by hand: show Settings. Opened by the keeper at login: stay quiet, unless the permission is missing.
        if !model.trusted || !(KeeperJob.openedByKeeper || CommandLine.arguments.contains("--quiet")) {
            SettingsWindowController.show(model: model, page: "general")
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        SettingsWindowController.show(model: model)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    private func checkTrust(ask: Bool) {
        let ok = ask
            ? AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
            : AXIsProcessTrusted()
        if ok != model.trusted {
            model.trusted = ok
            model.log("accessibility allowed: \(ok)")
        }
        if ok { watcher.start() } else { watcher.stop() }
    }

    // MARK: Marked text

    private func read(pid: pid_t, bundle: String, always: Bool) -> (Reading?, String) {
        let ax = SelectionReader.readAX(pid: pid)
        if let r = ax.reading { return (r, "method=\(r.method) role=\(ax.role ?? "-") rect=\(r.rect == nil ? "none" : "ax") editable=\(r.editable)") }
        let miss = ax.miss ?? .unsupported
        var detail = "ax=\(miss.rawValue) role=\(ax.role ?? "-")"
        guard miss != .secure, always || SelectionReader.copyWorthTrying(miss: miss, role: ax.role) else { return (nil, detail) }
        let text = SelectionReader.readByCopy()
        bar.ignoreKeysBefore = ProcessInfo.processInfo.systemUptime
        let how = SelectionReader.switchOn(pid: pid, bundle: bundle)
        detail += " copy=\(text == nil ? "empty" : "ok") switch=\(how)"
        guard let text else { return (nil, detail) }
        return (Reading(text: text, rect: nil, method: "copy", editable: false), "method=copy " + detail)
    }

    private func marked(_ gesture: MarkGesture, down: NSPoint, up: NSPoint) {
        guard model.settings.barOn, let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier != Bundle.main.bundleIdentifier,
              !model.settings.staysAway(bundleID: app.bundleIdentifier, name: app.localizedName) else { return }
        let bundle = app.bundleIdentifier ?? "?", name = app.localizedName ?? "?"
        if SelectionReader.secureTyping {
            model.log("\(name) | \(bundle) | \(gesture.rawValue) | skipped: secure typing is on")
            return
        }
        let started = Date()
        let (reading, detail) = read(pid: app.processIdentifier, bundle: bundle, always: false)
        let ms = Int(Date().timeIntervalSince(started) * 1000)
        guard let reading else {
            model.log("\(name) | \(bundle) | \(gesture.rawValue) | MISSED | \(detail) | \(ms) ms")
            return
        }
        // A rectangle far from the pointer is not the marked text (some apps answer with nonsense).
        var anchor = BarPlace.pointerAnchor(down: down, up: up)
        var from = "pointer"
        if let r = reading.rect, BarPlace.believable(r, up: up) { anchor = r; from = "ax" }
        let shown = bar.show(reading, anchor: anchor)
        model.log("\(name) | \(bundle) | \(gesture.rawValue) | \(shown ? "SHOWN" : "NOTHING FITS") | \(detail) | chars=\(reading.text.count) | place=\(from) | \(ms) ms")
    }

    /// Marked with Shift + arrow keys. Only the Mac's accessibility is asked (never a copy), so nothing happens
    /// in apps that do not say what is marked — the key ⌃ ⌥ T is there for those.
    private func keyMarked() {
        guard model.settings.barOn, let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier != Bundle.main.bundleIdentifier,
              !model.settings.staysAway(bundleID: app.bundleIdentifier, name: app.localizedName),
              !SelectionReader.secureTyping else { return }
        let bundle = app.bundleIdentifier ?? "?", name = app.localizedName ?? "?"
        let ax = SelectionReader.readAX(pid: app.processIdentifier)
        guard let reading = ax.reading else {
            model.log("\(name) | \(bundle) | keyboard | MISSED | ax=\(ax.miss?.rawValue ?? "-") role=\(ax.role ?? "-")")
            return
        }
        let p = NSEvent.mouseLocation
        let shown = bar.show(reading, anchor: reading.rect ?? CGRect(x: p.x, y: p.y - 9, width: 1, height: 18))
        model.log("\(name) | \(bundle) | keyboard | \(shown ? "SHOWN" : "NOTHING FITS") | method=\(reading.method) role=\(ax.role ?? "-") | chars=\(reading.text.count) | place=\(reading.rect == nil ? "pointer" : "ax")")
    }

    private func keyPressed() {
        guard let app = NSWorkspace.shared.frontmostApplication, app.bundleIdentifier != Bundle.main.bundleIdentifier else { return }
        let bundle = app.bundleIdentifier ?? "?", name = app.localizedName ?? "?"
        if SelectionReader.secureTyping { model.log("\(name) | \(bundle) | key | skipped: secure typing is on"); NSSound.beep(); return }
        let (reading, detail) = read(pid: app.processIdentifier, bundle: bundle, always: true)
        let p = NSEvent.mouseLocation
        guard let reading else { model.log("\(name) | \(bundle) | key | MISSED | \(detail)"); NSSound.beep(); return }
        let shown = bar.show(reading, anchor: reading.rect ?? CGRect(x: p.x, y: p.y - 9, width: 1, height: 18))
        model.log("\(name) | \(bundle) | key | \(shown ? "SHOWN" : "NOTHING FITS") | \(detail) | chars=\(reading.text.count)")
    }

    // MARK: A stage for pictures and checks: a small window with invented text and the list above it

    /// `what` = "<day|night>|<marked text>|<editable 1/0>".
    private func showStage(_ what: String) {
        let parts = what.components(separatedBy: "|")
        let night = parts.first == "night"
        let marked = parts.count > 1 && !parts[1].isEmpty ? parts[1] : "meet Karin on Thursday at 14:00"
        let editable = parts.count > 2 ? parts[2] == "1" : true
        let look = NSAppearance(named: night ? .darkAqua : .aqua)
        let size = NSSize(width: 460, height: 380)
        let screen = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
        let frame = NSRect(x: screen.midX - size.width / 2, y: screen.midY - size.height / 2, width: size.width, height: size.height)
        let w = stage ?? NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.level = .floating
        w.appearance = look
        w.contentView = NSHostingView(rootView: StageView(marked: marked))
        w.setFrame(frame, display: true)
        w.orderFrontRegardless()
        stage = w
        let width = (marked as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 15)]).width
        let anchor = CGRect(x: frame.midX - width / 2, y: frame.minY + StageView.lineFromBottom, width: width, height: 20)
        bar.show(Reading(text: marked, rect: anchor, method: "stage", editable: editable), anchor: anchor, appearance: look)
    }
}

/// The invented page behind the list in pictures.
struct StageView: View {
    static let lineFromBottom: CGFloat = 46
    let marked: String
    var body: some View {
        VStack(spacing: 6) {
            Spacer()
            Text(marked).font(.system(size: 15)).padding(.vertical, 1)
                .background(Color(nsColor: .selectedTextBackgroundColor))
                .frame(height: 20)
            Text("An invented note, to show the list.").font(.system(size: 12)).foregroundStyle(.secondary)
                .frame(height: 16)
        }
        .padding(.bottom, Self.lineFromBottom - 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .textBackgroundColor))
    }
}
