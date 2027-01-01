import SwiftUI
import AppKit
import UniformTypeIdentifiers
import TextMateCore

// The settings window: five pages in a sidebar, the page on the right, Cancel and Save at the foot.

enum SettingsPage: String, CaseIterable, Identifiable {
    case general, buttons, apps, guide, news
    var id: String { rawValue }
    var title: String {
        switch self {
        case .general: return "General"
        case .buttons: return "Buttons"
        case .apps: return "Apps"
        case .guide: return "How it works"
        case .news: return "What's new"
        }
    }
    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .buttons: return "square.grid.2x2"
        case .apps: return "app.dashed"
        case .guide: return "questionmark.circle"
        case .news: return "sparkles"
        }
    }
    var colour: Color {
        switch self {
        case .general: return Palette.general
        case .buttons: return Palette.buttons
        case .apps: return Palette.apps
        case .guide: return Palette.guide
        case .news: return Palette.news
        }
    }
    /// General, Buttons and Apps edit a draft; the guide pages only read.
    var edits: Bool { self == .general || self == .buttons || self == .apps }
}

/// A full-colour button that stays coloured when the window is not in front.
struct FullColourStyle: ButtonStyle {
    let tint: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body)
            .foregroundStyle(Color.white)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 7).fill(tint.opacity(configuration.isPressed ? 0.75 : 1)))
            .contentShape(RoundedRectangle(cornerRadius: 7))
    }
}

/// The quiet partner of the full-colour button (Cancel, Remove).
struct QuietStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body)
            .foregroundStyle(Color.primary)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.secondary.opacity(configuration.isPressed ? 0.30 : 0.18)))
            .contentShape(RoundedRectangle(cornerRadius: 7))
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    let quit: () -> Void
    let close: () -> Void
    @State private var page: SettingsPage = .general
    @State private var draft: TextMateSettings
    /// The city list is open: esc closes the list and ↩ picks there, before they reach the window.
    @State private var picking = false

    init(model: AppModel, quit: @escaping () -> Void, close: @escaping () -> Void) {
        self.model = model
        self.quit = quit
        self.close = close
        _draft = State(initialValue: model.settings)
    }

    var body: some View {
        HStack(spacing: 0) {
            List(SettingsPage.allCases, selection: Binding<SettingsPage?>(get: { page }, set: { if let p = $0 { page = p } })) { p in
                Label { Text(p.title) } icon: { Image(systemName: p.symbol).foregroundStyle(p.colour) }
                    .tag(p)
                    .accessibilityIdentifier("settings.tab.\(p.rawValue)")
            }
            .listStyle(.sidebar)
            .frame(width: 160)
            Divider()
            VStack(spacing: 0) {
                pageView.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                Divider()
                footer
            }
        }
        .frame(minWidth: 620, idealWidth: 620, minHeight: 520, idealHeight: 520)
        .onReceive(NotificationCenter.default.publisher(for: SettingsWindowController.showPageNote)) { note in
            if let raw = note.object as? String, let p = SettingsPage(rawValue: raw) { page = p }
        }
        .onReceive(NotificationCenter.default.publisher(for: SettingsWindowController.freshDraftNote)) { _ in
            draft = model.settings
        }
    }

    @ViewBuilder private var pageView: some View {
        switch page {
        case .general: GeneralPage(model: model, draft: $draft, picking: $picking, quit: quit)
        case .buttons: ButtonsPage(draft: $draft)
        case .apps: AppsPage(draft: $draft)
        case .guide: HowItWorksView()
        case .news: WhatsNewView()
        }
    }

    private func save() {
        guard !picking else { return }
        let loginChanged = draft.openAtLogin != model.settings.openAtLogin
        model.save(draft)
        if loginChanged && !AppModel.isDemo { KeeperJob.apply(wanted: draft.openAtLogin) }
        close()
    }

    private func cancel() {
        guard !picking else { picking = false; return }
        draft = model.settings
        close()
    }

    @ViewBuilder private var footer: some View {
        HStack(spacing: 8) {
            Spacer()
            if page.edits {
                Button(action: cancel) { Label("Cancel", systemImage: "xmark").frame(width: 84) }
                    .buttonStyle(QuietStyle())
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("settings.cancel")
                Button(action: save) { Label("Save", systemImage: "checkmark").frame(width: 84) }
                    .buttonStyle(FullColourStyle(tint: page.colour))
                    .keyboardShortcut("s", modifiers: .command)
                    .accessibilityIdentifier("settings.save")
                // Return saves too.
                Button("", action: save).keyboardShortcut(.defaultAction).frame(width: 0, height: 0).opacity(0)
                    .accessibilityHidden(true)
            } else {
                Button(action: cancel) { Label("Done", systemImage: "checkmark").frame(width: 84) }
                    .buttonStyle(FullColourStyle(tint: page.colour))
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("settings.done")
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
    }
}

// MARK: - Shared pieces

private struct PageHeader: View {
    let page: SettingsPage
    var body: some View {
        Label(page.title, systemImage: page.symbol).font(.title3.bold()).foregroundStyle(page.colour)
            .padding(.horizontal, 12).padding(.vertical, 8)
    }
}

private struct Note: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.caption).foregroundStyle(.secondary) }
}

// MARK: - General

private struct GeneralPage: View {
    @ObservedObject var model: AppModel
    @Binding var draft: TextMateSettings
    @Binding var picking: Bool
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PageHeader(page: .general)
            VStack(alignment: .leading, spacing: 8) {
                Toggle("The list appears by itself after marking text", isOn: $draft.barOn)
                    .accessibilityIdentifier("settings.barOn")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Key for the list: \(HotKey.words)").font(.body)
                    Note("Works too when you marked text with the keyboard.")
                }
                Note("Hold ⌘ while marking: the list stays away this one time.")
                Toggle("Open at login", isOn: $draft.openAtLogin)
                    .accessibilityIdentifier("settings.openAtLogin")
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Time zones: show the time in").font(.body)
                    Note("Mark a time like \"3 pm EST\", \"6 p.m. Pacific\" or \"15:00 New York\"; the list shows it in the cities chosen here.")
                    SearchPickButton(items: WorldClock.cities.map { PickItem(id: $0.name, name: $0.name) },
                                     chosen: Set(draft.clockCities), several: true, label: "Choose cities…", tint: Palette.general,
                                     key: "settings.cities", isOpen: $picking) { name in
                        draft.clockCities = WorldClock.toggled(name, in: draft.clockCities)
                    }
                    Text(draft.clockCities.isEmpty ? "No city chosen." : draft.clockCities.joined(separator: ", "))
                        .font(.body).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("settings.cities.shown")
                }
                Divider()
                if model.trusted {
                    Label("The Mac allows AMS Text Mate to see marked text.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Color.green)
                        .accessibilityIdentifier("settings.trusted")
                } else {
                    Label("The Mac must allow AMS Text Mate to see marked text.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color.orange)
                        .accessibilityIdentifier("settings.notTrusted")
                    Button {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: { Label("Open Privacy Settings", systemImage: "gearshape") }
                    .buttonStyle(FullColourStyle(tint: Palette.general))
                    .accessibilityIdentifier("settings.openPrivacy")
                }
                Divider()
                Text("Version \(AppModel.version) (\(AppModel.build))").font(.caption).foregroundStyle(.secondary)
                    .accessibilityIdentifier("settings.version")
                Button(action: quit) { Label("Quit AMS Text Mate", systemImage: "power") }
                    .buttonStyle(FullColourStyle(tint: Palette.news))
                    .accessibilityIdentifier("settings.quit")
            }
            .font(.body)
            .padding(.horizontal, 12)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Buttons

private struct ButtonsPage: View {
    @Binding var draft: TextMateSettings

    private let legend: [(ButtonGroup, String)] = [
        (.edit, "Edit the text"), (.lookUp, "Look it up"), (.workOut, "Work it out"), (.sendTo, "Send it to"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PageHeader(page: .buttons)
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Lock the order", isOn: $draft.orderLocked).font(.body).toggleStyle(.switch).controlSize(.small)
                    .accessibilityIdentifier("settings.orderLocked")
                Note("Switch the lock off to drag the buttons into your order, then lock it again. The list shows only the buttons that fit the marked text. To pick a line with the keyboard, press the keys in its mark: Option + the letter (⌥C), or Control + Option + the number (⌃⌥3). Sixteen buttons have a letter (P, C, T, D, U, L, W, M, R, N, X, S, Y, I, A, O); a button without a letter has its place number while it is among your first nine. Plain typing replaces the marked text.")
                HStack(spacing: 12) {
                    ForEach(legend, id: \.0) { g, name in
                        HStack(spacing: 4) {
                            Circle().fill(Palette.group(g)).frame(width: 8, height: 8)
                            Text(name).font(.caption).foregroundStyle(Palette.group(g))
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .padding(.horizontal, 12).padding(.bottom, 4)
            List {
                ForEach(draft.order, id: \.self) { id in
                    HStack(spacing: 8) {
                        if !draft.orderLocked { Image(systemName: "line.3.horizontal").foregroundStyle(.secondary).frame(width: 16) }
                        Image(systemName: id.symbol).foregroundStyle(Palette.group(id.group)).frame(width: 20)
                        Text(id.word).font(.body)
                        if let n = id.letter ?? draft.number(of: id).map(String.init) {
                            // The same soft mark as in the list, right beside the word.
                            let place = id.letter == nil ? draft.number(of: id) : nil
                            Text(place.map { ListKeys.label(number: $0) } ?? ListKeys.label(letter: n)).font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(Palette.group(id.group)).padding(.horizontal, 5).frame(height: 17)
                                .background(Capsule().fill(Palette.group(id.group).opacity(Palette.keyWash)))
                                .fixedSize()
                                .help("\(place.map { ListKeys.words(number: $0) } ?? ListKeys.words(letter: n)) picks this button in the list")
                                .accessibilityIdentifier("settings.number.\(id.rawValue)")
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { !draft.off.contains(id) },
                            set: { on in
                                if on { draft.off.removeAll { $0 == id } }
                                else if !draft.off.contains(id) { draft.off.append(id) }
                            }))
                            .labelsHidden().toggleStyle(.switch).controlSize(.small)
                            .accessibilityIdentifier("settings.button.\(id.rawValue)")
                    }
                    .padding(.vertical, 1)
                    .accessibilityIdentifier("settings.row.\(id.rawValue)")
                }
                .onMove(perform: draft.orderLocked ? nil : { from, to in draft.order.move(fromOffsets: from, toOffset: to) })
            }
            .listStyle(.inset)
            .accessibilityIdentifier("settings.buttonList")
        }
    }
}

// MARK: - Apps

private struct AppsPage: View {
    @Binding var draft: TextMateSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                PageHeader(page: .apps)
                Spacer()
                Button(action: add) { Label("Add app…", systemImage: "plus") }
                    .buttonStyle(FullColourStyle(tint: Palette.apps))
                    .accessibilityIdentifier("settings.addApp")
                    .padding(.trailing, 12)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("The list stays away in these apps").font(.body)
                Note("It never appears in password fields.")
            }
            .padding(.horizontal, 12).padding(.bottom, 4)
            List {
                ForEach(draft.stayAway) { app in
                    HStack(spacing: 8) {
                        Text(app.name).font(.body)
                        Spacer()
                        Button { draft.stayAway.removeAll { $0.id == app.id } } label: {
                            Label("Remove", systemImage: "minus.circle")
                        }
                        .buttonStyle(QuietStyle())
                        .accessibilityIdentifier("settings.removeApp.\(app.id)")
                    }
                    .padding(.vertical, 1)
                }
            }
            .listStyle(.inset)
            .accessibilityIdentifier("settings.appList")
        }
    }

    private func add() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.prompt = "Add"
        guard panel.runModal() == .OK, let url = panel.url, let bundle = Bundle(url: url),
              let id = bundle.bundleIdentifier else { return }
        let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? url.deletingPathExtension().lastPathComponent
        if !draft.stayAway.contains(where: { $0.id == id }) {
            draft.stayAway.append(AwayApp(id: id, name: name))
        }
    }
}

// MARK: - The window

final class SettingsWindowController {
    static let showPageNote = Notification.Name("AMSTextMateShowPage")
    static let freshDraftNote = Notification.Name("AMSTextMateFreshDraft")
    private static var window: NSWindow?

    /// Opens the settings window (once); `page` is "general", "buttons", "apps", "guide" or "news".
    static func show(model: AppModel, page: String? = nil) {
        let fresh = window == nil || window?.isVisible == false
        if window == nil {
            let view = SettingsView(model: model, quit: { NSApp.terminate(nil) }, close: { window?.orderOut(nil) })
            let w = NSWindow(contentViewController: NSHostingController(rootView: view))
            w.title = "AMS Text Mate"
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        } else if fresh {
            // A window closed with the red dot starts again from what is saved.
            NotificationCenter.default.post(name: freshDraftNote, object: nil)
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
        let target = page.flatMap { SettingsPage(rawValue: $0) }?.rawValue
        if let target {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                NotificationCenter.default.post(name: showPageNote, object: target)
            }
        }
    }
}
