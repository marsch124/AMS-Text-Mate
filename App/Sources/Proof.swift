import AppKit
import SwiftUI

/// The proof: does the bar appear dependably in his apps? Counts per app, and a diary file for the details.
/// The marked text itself is never written anywhere — only its length.
final class Proof: ObservableObject {
    struct Line: Identifiable, Codable {
        var id: String      // bundle identifier
        var name: String
        var shown = 0
        var missed = 0
    }

    static let apps: [(String, String)] = [
        ("com.apple.Safari", "Safari"), ("com.google.Chrome", "Google Chrome"),
        ("com.schabbauer.AMSMailCompanion", "AMS Mail Companion"), ("com.readdle.SparkDesktop-setapp", "Spark Mail"),
        ("com.apple.Notes", "Notes"), ("com.agiletortoise.Drafts-OSX", "Drafts"), ("md.obsidian", "Obsidian"),
        ("com.schabbauer.AMSPara", "PARAGON"), ("com.anthropic.claudefordesktop", "Claude"),
        ("com.apple.iWork.Pages", "Pages"), ("com.microsoft.Word", "Microsoft Word"),
        ("notion.id", "Notion"), ("com.apple.MobileSMS", "Messages"),
    ]

    @Published var lines: [Line]
    @Published var others: [Line] = []
    @Published var trusted = false
    @Published var on: Bool { didSet { UserDefaults.standard.set(on, forKey: "barOn") } }

    private let logURL: URL
    private let stamp: DateFormatter = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"; return f }()

    init() {
        let d = UserDefaults.standard
        on = d.object(forKey: "barOn") as? Bool ?? true
        var saved: [String: Line] = [:]
        if let data = d.data(forKey: "proofCounts"), let all = try? JSONDecoder().decode([Line].self, from: data) {
            for l in all { saved[l.id] = l }
        }
        lines = Self.apps.map { saved[$0.0] ?? Line(id: $0.0, name: $0.1) }
        let known = Set(Self.apps.map(\.0))
        others = saved.values.filter { !known.contains($0.id) }.sorted { $0.name < $1.name }
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/AMS Text Mate")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        logURL = dir.appendingPathComponent("proof.log")
    }

    func write(_ text: String) {
        let line = "\(stamp.string(from: Date())) | \(text)\n"
        guard let data = line.data(using: .utf8) else { return }
        if let h = try? FileHandle(forWritingTo: logURL) {
            defer { try? h.close() }
            _ = try? h.seekToEnd()
            try? h.write(contentsOf: data)
        } else {
            try? data.write(to: logURL)
        }
    }

    func count(bundle: String, name: String, shown: Bool) {
        func bump(_ l: inout Line) { if shown { l.shown += 1 } else { l.missed += 1 } }
        if let i = lines.firstIndex(where: { $0.id == bundle }) { bump(&lines[i]) }
        else if let i = others.firstIndex(where: { $0.id == bundle }) { bump(&others[i]) }
        else { var l = Line(id: bundle, name: name); bump(&l); others.append(l) }
        if let data = try? JSONEncoder().encode(lines + others) { UserDefaults.standard.set(data, forKey: "proofCounts") }
    }

    func reset() {
        lines = Self.apps.map { Line(id: $0.0, name: $0.1) }
        others = []
        UserDefaults.standard.removeObject(forKey: "proofCounts")
        write("counts reset")
    }
}

/// A main button in full colour that stays coloured when the window is not in front.
struct FullButton: ButtonStyle {
    var color: Color = Color(nsColor: .systemBlue)
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 6).fill(color.opacity(configuration.isPressed ? 0.75 : 1)))
    }
}

struct ProofView: View {
    @ObservedObject var proof: Proof
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Proof").font(.headline).foregroundStyle(BarColors.group(0))
                Spacer()
                Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") · key \(HotKey.words)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if proof.trusted {
                Label("The Mac allows AMS Text Mate to see marked text.", systemImage: "checkmark.circle.fill")
                    .font(.callout).foregroundStyle(BarColors.group(2))
            } else {
                VStack(alignment: .leading, spacing: 5) {
                    Label("The Mac must first allow AMS Text Mate to see marked text.", systemImage: "exclamationmark.triangle.fill")
                        .font(.callout).foregroundStyle(BarColors.group(1))
                    Text("Press the button, then switch on “AMS Text Mate” in the list that opens.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                    } label: { Label("Open Privacy Settings", systemImage: "gearshape") }
                        .buttonStyle(FullButton())
                        .accessibilityIdentifier("proof.openSettings")
                }
            }
            Toggle("The bar appears by itself after marking text", isOn: $proof.on).font(.callout)
            Text("Mark some text with the mouse in each app, a few times. Each time the bar appears, the app's count goes up.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                ForEach(proof.lines) { row($0) }
                ForEach(proof.others) { row($0, other: true) }
            }
            .padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))

            VStack(alignment: .leading, spacing: 2) {
                Label("Green tick: the bar appeared", systemImage: "checkmark.circle.fill").foregroundStyle(BarColors.group(2))
                Label("Orange triangle: marked with the mouse, but no text found", systemImage: "exclamationmark.triangle.fill").foregroundStyle(BarColors.group(1))
                Label("Grey ring: not tried yet", systemImage: "circle").foregroundStyle(.secondary)
            }
            .font(.caption)

            HStack {
                Button { proof.reset() } label: { Label("Start again", systemImage: "arrow.counterclockwise") }
                Spacer()
                Button { quit() } label: { Label("Quit AMS Text Mate", systemImage: "power") }
                Button { NSApp.keyWindow?.close() } label: { Label("Done", systemImage: "checkmark") }
                    .buttonStyle(FullButton()).keyboardShortcut(.cancelAction)
            }
        }
        .padding(12)
        .frame(width: 430)
    }

    private func row(_ l: Proof.Line, other: Bool = false) -> some View {
        HStack(spacing: 8) {
            if l.shown > 0 {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(BarColors.group(2))
            } else if l.missed > 0 {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(BarColors.group(1))
            } else {
                Image(systemName: "circle").foregroundStyle(.secondary)
            }
            Text(l.name).font(.callout).foregroundStyle(other ? .secondary : .primary)
            if l.shown > 0 { Text("bar appeared \(l.shown) ×").font(.caption).foregroundStyle(BarColors.group(2)) }
            if l.missed > 0 { Text("no text found \(l.missed) ×").font(.caption).foregroundStyle(BarColors.group(1)) }
            Spacer()
        }
        .padding(.horizontal, 8).frame(height: 22)
    }
}
