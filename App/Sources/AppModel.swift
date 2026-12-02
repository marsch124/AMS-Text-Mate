import AppKit
import SwiftUI
import TextMateCore

/// What the whole app shares: the settings, the permission, the currency rates and the diary.
final class AppModel: ObservableObject {
    static let shared = AppModel()

    /// The saved settings. Change them only through `save(_:)`.
    @Published private(set) var settings: TextMateSettings
    /// True when the Mac allows the app to see marked text (Privacy, Accessibility).
    @Published var trusted = false
    /// Currency rates per 1 EUR (European Central Bank, once a day).
    @Published private(set) var rates: [String: Double] = [:]

    let folder: URL
    private var settingsFile: URL { folder.appendingPathComponent("settings.json") }
    private var ratesFile: URL { folder.appendingPathComponent("rates.json") }
    private let logURL: URL
    private let stamp: DateFormatter = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"; return f }()

    static var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1" }
    static var build: String { Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1" }
    /// Picture mode: sample values, nothing read from or written to his files.
    static let isDemo = CommandLine.arguments.contains("-demo")

    private init() {
        let fm = FileManager.default
        folder = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("AMS Text Mate", isDirectory: true)
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let logs = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/AMS Text Mate")
        try? fm.createDirectory(at: logs, withIntermediateDirectories: true)
        logURL = logs.appendingPathComponent(Self.isDemo ? "demo.log" : "diary.log")
        if !Self.isDemo, let data = try? Data(contentsOf: folder.appendingPathComponent("settings.json")),
           let saved = try? JSONDecoder().decode(TextMateSettings.self, from: data) {
            settings = saved
        } else {
            settings = .fresh
        }
        loadRates()
    }

    /// Saves new settings. A file that cannot be written leaves the settings in use and says so in the diary.
    func save(_ new: TextMateSettings) {
        var s = new
        s.normalise()
        guard s != settings else { return }
        settings = s
        guard !Self.isDemo else { return }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        do { try enc.encode(s).write(to: settingsFile, options: .atomic) } catch { log("settings not saved: \(error.localizedDescription)") }
    }

    // MARK: Diary (never the marked text itself, only its length)

    func log(_ text: String) {
        let line = "\(stamp.string(from: Date())) | \(text)\n"
        guard let data = line.data(using: .utf8) else { return }
        if let h = try? FileHandle(forWritingTo: logURL) {
            defer { try? h.close() }
            // The diary starts again when it grows past 1 MB.
            if let end = try? h.seekToEnd(), end > 1_000_000 { try? h.truncate(atOffset: 0) }
            try? h.write(contentsOf: data)
        } else {
            try? data.write(to: logURL)
        }
    }

    // MARK: Currency rates (the bank's public daily file; nothing about the user is sent)

    func loadRates() {
        if Self.isDemo { rates = ["EUR": 1, "SEK": 11.0, "USD": 1.10, "GBP": 0.85, "NOK": 11.6, "DKK": 7.46]; return }
        if let data = try? Data(contentsOf: ratesFile), let saved = try? JSONDecoder().decode([String: Double].self, from: data) {
            rates = saved
        }
        let age = (try? FileManager.default.attributesOfItem(atPath: ratesFile.path)[.modificationDate] as? Date).map { Date().timeIntervalSince($0) }
        if let age, age < 12 * 3600, !rates.isEmpty { return }
        guard let url = URL(string: "https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml") else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let self, let data else { return }
            let fresh = Rates.parse(ecbXML: data)
            guard !fresh.isEmpty else { return }
            DispatchQueue.main.async {
                self.rates = fresh
                if let out = try? JSONEncoder().encode(fresh) { try? out.write(to: self.ratesFile, options: .atomic) }
            }
        }.resume()
    }
}
