import AppKit
import Carbon.HIToolbox
import Translation
import TextMateCore

/// Turns marked text into the list's lines, and does what a clicked line says.
final class BarController {
    let panel = BarPanel()
    private let model: AppModel
    private var reading: Reading?
    /// Key presses older than this are our own ⌘C or ⌘V and must not close the list.
    var ignoreKeysBefore: TimeInterval = 0

    init(model: AppModel) { self.model = model }

    func hide() { panel.hide() }

    // MARK: The lines for a marked text

    private func context(_ r: Reading) -> Context {
        let trimmed = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
        var misspelled = false
        if r.editable, !trimmed.isEmpty, !trimmed.contains(where: { $0.isWhitespace }) {
            let wrong = NSSpellChecker.shared.checkSpelling(of: trimmed, startingAt: 0)
            misspelled = wrong.location != NSNotFound && wrong.length > 0 && !guesses(trimmed).isEmpty
        }
        var exists = false
        if Paths.looksLikePath(r.text) {
            exists = FileManager.default.fileExists(atPath: Paths.expanded(r.text, home: NSHomeDirectory()))
        }
        return Context(text: r.text, editable: r.editable,
                       clipboardHasText: !(NSPasteboard.general.string(forType: .string) ?? "").isEmpty,
                       misspelled: misspelled, pathExists: exists)
    }

    private func guesses(_ word: String) -> [String] {
        let range = NSRange(location: 0, length: (word as NSString).length)
        return Array((NSSpellChecker.shared.guesses(forWordRange: range, in: word, language: nil, inSpellDocumentWithTag: 0) ?? []).prefix(5))
    }

    func lines(for r: Reading) -> [BarLine] {
        var out: [BarLine] = []
        for b in Fit.buttons(for: context(r), enabled: model.settings.shown) {
            var line = BarLine(id: b.rawValue, button: b, symbol: b.symbol, word: b.word)
            switch b {
            case .calculate:
                guard let v = Calc.evaluate(r.text) else { continue }
                line.answer = "= " + Calc.format(v)
                line.copyText = Calc.format(v)
            case .convert:
                guard let c = Units.convert(r.text) else { continue }
                line.answer = c.text
            case .currency:
                // No rates yet (first start without a network): the line stays out, and the rates are asked for again.
                guard let a = Money.parse(r.text), let sek = Rates.sek(a, rates: model.rates) else { model.loadRates(); continue }
                line.answer = Money.format(sek: sek)
            default: break
            }
            out.append(line)
        }
        return out
    }

    /// Shows the list for a marked text. False when no button fits (nothing is shown then).
    @discardableResult
    func show(_ r: Reading, anchor: CGRect, appearance: NSAppearance? = nil) -> Bool {
        let all = lines(for: r)
        guard !all.isEmpty else { return false }
        reading = r
        panel.show(lines: all, anchor: anchor, appearance: appearance) { [weak self] line in self?.act(line) }
        return true
    }

    // MARK: A click

    func act(id: String) {
        if let line = panel.model.lines.first(where: { $0.id == id }) { act(line) }
    }

    private func act(_ line: BarLine) {
        guard let r = reading else { return }
        model.log("act | \(line.isGuess ? "guess" : line.button.rawValue)")
        if line.isGuess { hide(); replace(with: line.word); return }
        if line.copied || line.busy { return }
        if let answer = line.answer { copy(line.copyText ?? answer, line: line.id); return }
        switch line.button {
        case .pastePlain:
            guard let s = NSPasteboard.general.string(forType: .string) else { return }
            hide(); replace(with: s)
        case .uppercase: hide(); replace(with: Transform.uppercase(r.text))
        case .lowercase: hide(); replace(with: Transform.lowercase(r.text))
        case .sortLines: hide(); replace(with: Transform.sortLines(r.text))
        case .spelling:
            let word = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
            panel.swap(lines: guesses(word).enumerated().map { i, g in
                BarLine(id: "guess\(i)", button: .spelling, symbol: "arrow.turn.down.right", word: g, isGuess: true)
            })
        case .search: open(Outgoing.search(r.text)); hide()
        case .openLink: Links.find(in: r.text).forEach { open($0) }; hide()
        case .translate:
            panel.model.translateText = r.text
            panel.model.update("translate") { $0.busy = true; $0.word = "Translating…" }
            panel.model.translation = TranslationSession.Configuration(source: nil, target: Locale.Language(identifier: "en"))
        case .dictionary:
            let word = Outgoing.oneLine(r.text)
            var allowed = CharacterSet.alphanumerics; allowed.insert(charactersIn: "-._~")
            open(URL(string: "dict://" + (word.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")))
            hide()
        case .revealInFinder:
            let path = Paths.expanded(r.text, home: NSHomeDirectory())
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
            hide()
        case .paragon: open(Outgoing.paragon(r.text)); hide()
        case .calendar: open(Outgoing.calendar(r.text)); hide()
        case .calculate, .convert, .currency: break   // these always carry an answer
        }
    }

    private func open(_ url: URL?) {
        guard let url else { return }
        NSWorkspace.shared.open(url)
    }

    private func copy(_ text: String, line id: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
        panel.model.update(id) { $0.copied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.hide() }
    }

    /// Puts `text` in place of the marked text: the text goes onto the clipboard, ⌘V is pressed for the app in
    /// front, and the old clipboard comes back a moment later.
    private func replace(with text: String) {
        let pb = NSPasteboard.general
        let saved = SelectionReader.snapshot(pb)
        pb.clearContents()
        pb.setString(text, forType: .string)
        SelectionReader.press(CGKeyCode(kVK_ANSI_V))
        ignoreKeysBefore = ProcessInfo.processInfo.systemUptime + 0.2
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            // Only put the old clipboard back when nobody copied something new in the meantime.
            guard pb.string(forType: .string) == text else { return }
            SelectionReader.restore(saved, to: pb)
        }
    }
}
