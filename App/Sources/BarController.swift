import AppKit
import CoreServices
import Carbon.HIToolbox
import Translation
import NaturalLanguage
import TextMateCore

/// Turns marked text into the list's lines, and does what a clicked line says.
final class BarController {
    let panel = BarPanel()
    private let model: AppModel
    private var reading: Reading?
    /// Key presses older than this are our own ⌘C or ⌘V and must not close the list.
    var ignoreKeysBefore: TimeInterval = 0

    private let numbers = NumberKeys()
    /// Counts the lines picked on this list, so a slow answer knows whether another line was picked after it.
    private var acts = 0
    private var flipped = false

    init(model: AppModel) {
        self.model = model
        numbers.onNumber = { [weak self] n in self?.pick(number: n) }
        numbers.onLetter = { [weak self] l in self?.pick(letter: l) }
        numbers.onEscape = { [weak self] in self?.hide() }
        panel.onFlip = { [weak self] in
            guard let self, let r = self.reading else { return }
            let flipped = !self.flipped
            self.flipped = flipped
            self.translate(r.text, flipped: flipped)
        }
        panel.onSettings = { [weak self] in
            guard let self else { return }
            self.hide()
            SettingsWindowController.show(model: self.model)
        }
        panel.onShown = { [weak self] numbers, letters in
            guard let self else { return }
            if self.panel.isVisible && !AppModel.isDemo { self.numbers.take(numbers: numbers, letters: letters) } else { self.numbers.release() }
        }
    }

    /// What this key is to the list right now (a letter or number it shows, or Escape); nil when the list does not hold it.
    func takes(_ code: UInt16) -> ListKeys.Kind? { panel.isVisible ? numbers.taken[code] : nil }

    /// Number key `n` picks the line that shows `n`, as a click would; the line lights up for a moment first.
    func pick(number n: Int) {
        pick(where: { $0.letter == nil && $0.number == n }, log: "number \(n)")
    }

    func pick(letter l: String) {
        pick(where: { $0.letter == l }, log: "letter \(l)")
    }

    private func pick(where match: (BarLine) -> Bool, log: String) {
        let shown = panel.model
        guard panel.isVisible, let line = shown.lines.first(where: match) else { return }
        model.log("key | \(log)")
        shown.flash = line.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            shown.flash = nil
            // Typing during the flash closed the list: then the line does nothing.
            guard let self, self.panel.model === shown, self.panel.isVisible else { return }
            self.act(line)
        }
    }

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
        var c = Context(text: r.text, editable: r.editable,
                        clipboardHasText: !(NSPasteboard.general.string(forType: .string) ?? "").isEmpty,
                        misspelled: misspelled, pathExists: exists, speaking: Speaker.shared.isSpeaking)
        c.canCollect = collectable() != nil
        return c
    }

    /// The clipboard's text when Collect may add to it: plain text only. A copied file or picture would turn into its
    /// name, and what a password manager marked as secret or passing is left alone.
    private func collectable() -> String? {
        let pb = NSPasteboard.general
        let types = pb.types ?? []
        let never: Set<String> = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "com.agilebits.onepassword"]
        // A picture beside real text (Excel, Word and Numbers add one to every copy) is fine; a picture alone is not.
        let picture = types.contains(.tiff) || types.contains(.png)
        let document = types.contains(.rtf) || types.contains(.html)
        guard !types.contains(.fileURL), !picture || document,
              !types.contains(where: { never.contains($0.rawValue) }),
              let s = pb.string(forType: .string), !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return s
    }

    private func guesses(_ word: String) -> [String] {
        let range = NSRange(location: 0, length: (word as NSString).length)
        return Array((NSSpellChecker.shared.guesses(forWordRange: range, in: word, language: nil, inSpellDocumentWithTag: 0) ?? []).prefix(5))
    }

    func lines(for r: Reading) -> [BarLine] {
        var out: [BarLine] = []
        for b in Fit.buttons(for: context(r), enabled: model.settings.shown) {
            var line = BarLine(id: b.rawValue, button: b, symbol: b.symbol, word: b.word)
            line.letter = b.letter
            line.number = b.letter == nil ? model.settings.number(of: b) : nil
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
            case .worldClock:
                // The list shows the weekday only ("Mon 18:00 Los Angeles") so a line fits; a click copies the full date.
                guard let a = WorldClock.convert(r.text, show: model.settings.clockCities, shortDay: true) else { continue }
                line.answer = a
                line.tight = true
                line.note = WorldClock.timeLeft(r.text)
                line.copyText = WorldClock.convert(r.text, show: model.settings.clockCities)
            case .calendar:
                // A time in another place: the calendar gets it in the Mac's own time, and the line says which.
                if let event = WorldClock.localEvent(r.text) {
                    line.word = "Calendar · " + event.label
                    line.sendText = event.text
                }
            case .dateInfo:
                guard let a = DateInfo.answer(r.text) else { continue }
                line.answer = a; line.tight = true
            case .addUp:
                guard let a = LineSum.answer(r.text) else { continue }
                line.answer = a.shown; line.copyText = a.copy; line.tight = true
            case .percent:
                guard let a = Percent.answer(r.text) else { continue }
                line.answer = a.shown; line.copyText = a.copy
            case .vat:
                guard let a = Vat.answer(r.text) else { continue }
                line.answer = a.shown; line.copyText = a.copy; line.tight = true
            case .count:
                guard let a = TextCount.answer(r.text) else { continue }
                line.answer = a; line.tight = true
            case .parcel:
                if let p = Parcel.find(r.text) { line.word = "Track · " + p.carrier }
            case .speak:
                if Speaker.shared.isSpeaking { line.word = "Stop reading"; line.symbol = "stop.circle" }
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
        flipped = false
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
        if line.isGuess { hide(); replace(with: Transform.keepingEdges(of: r.text, around: line.word)); return }
        if line.copied || line.busy { return }
        // The line as the list shows it now: a second press while it is still looking up does nothing.
        if let now = panel.model.lines.first(where: { $0.id == line.id }), now.busy || now.copied { return }
        acts += 1
        if line.button == .lexicon, line.answer != nil, let shown = lexiconShown {   // Lexicon: the whole article in Text Mate's own window
            hide(); let log = model.log; MainActor.assumeIsolated { LexiconWindow.show(entry: shown.entry, lang: shown.lang, picture: shown.picture, log: log) }; return
        }
        if let answer = line.answer { copy(line.copyText ?? answer, line: line.id); return }
        switch line.button {
        case .pastePlain:
            guard let s = NSPasteboard.general.string(forType: .string) else { return }
            hide(); replace(with: s)
        case .uppercase:
            if r.editable { hide(); replace(with: Transform.uppercase(r.text)) }
            else { copy(Transform.uppercase(r.text), line: line.id) }   // read-only text: the result goes on the clipboard
        case .lowercase:
            if r.editable { hide(); replace(with: Transform.lowercase(r.text)) }
            else { copy(Transform.lowercase(r.text), line: line.id) }
        case .sortLines: hide(); replace(with: Transform.sortLines(r.text))
        case .spelling:
            let word = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
            panel.swap(lines: guesses(word).enumerated().map { i, g in
                BarLine(id: "guess\(i)", button: .spelling, symbol: "arrow.turn.down.right", word: g, isGuess: true, number: i + 1)
            })
        case .search: open(Outgoing.search(r.text)); hide()
        case .youtube: open(Outgoing.youtube(r.text)); hide()
        case .images: open(Outgoing.images(r.text)); hide()
        case .askClaude:
            // No Claude app on this Mac: the line says so and the list stays, never a click that does nothing.
            guard let url = Outgoing.askClaude(r.text), NSWorkspace.shared.urlForApplication(toOpen: url) != nil else {
                model.log("ask claude | no app takes the link")
                panel.model.update("askClaude") { $0.word = "Claude app not found" }
                return
            }
            open(url); hide()
        case .cleanLink:
            guard let clean = CleanLink.clean(r.text), let link = CleanLink.link(r.text) else { return }
            if r.editable { hide(); replace(with: clean) } else { copy(link, line: line.id) }   // read-only text: the link alone goes on the clipboard
        case .collect:
            // The clipboard may have changed since the list came up: checked again.
            guard let copied = collectable() else { panel.model.update("collect") { $0.word = "Nothing copied to add to" }; return }
            copy(Collect.joined(copied: copied, adding: r.text), line: line.id)
        case .otherWords: otherWords(r.text)
        case .openLink: Links.find(in: r.text).forEach { open($0) }; hide()
        case .translate: translate(r.text, flipped: false)
        case .dictionary:
            let word = Outgoing.oneLine(r.text)
            // The meaning from the Mac's own dictionaries goes into the list; a click copies it.
            let ns = word as NSString
            if let full = DCSCopyTextDefinition(nil, word as CFString, CFRangeMake(0, ns.length))?.takeRetainedValue() as String?,
               !full.isEmpty {
                let shown = full.count > 320 ? String(full.prefix(320)) + "…" : full
                model.log("dictionary | meaning shown | chars=\(full.count)")
                panel.model.update("dictionary") { $0.answer = shown; $0.copyText = full }
                return
            }
            model.log("dictionary | no meaning, opened the Dictionary app")
            var allowed = CharacterSet.alphanumerics; allowed.insert(charactersIn: "-._~")
            open(URL(string: "dict://" + (word.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")))
            hide()
        case .lexicon: lexicon(r.text)
        case .revealInFinder:
            let path = Paths.expanded(r.text, home: NSHomeDirectory())
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
            hide()
        case .paragon: sendToParagon(Outgoing.paragon(r.text)); hide()
        case .calendar: open(Outgoing.calendar(line.sendText ?? r.text)); hide()
        case .tidy:
            // The Mac's spelling check decides whether a word split at a line end is one word ("exam-/ple") or keeps its hyphen.
            guard let tidy = Tidy.clean(r.text, isWord: { NSSpellChecker.shared.checkSpelling(of: $0, startingAt: 0).location == NSNotFound }) else { return }
            if r.editable { hide(); replace(with: tidy) } else { copy(tidy, line: line.id) }   // read-only text: the result goes on the clipboard
        case .map: open(Address.find(r.text).flatMap(Address.mapURL)); hide()
        case .parcel: open(Parcel.find(r.text)?.url); hide()
        case .newMail: open(MailAddress.find(r.text).flatMap(MailAddress.newMailURL)); hide()
        case .speak:
            // A line that says "Stop reading" only ever stops, also when the voice has just finished by itself.
            if line.symbol == "stop.circle" { Speaker.shared.stop() } else { Speaker.shared.read(r.text) }
            hide()
        case .calculate, .convert, .currency, .worldClock, .dateInfo, .addUp, .percent, .vat, .count: break   // these always carry an answer
        }
    }


    /// Other words: asks the word service for words of the same meaning and shows them as lines; a click on one puts
    /// it in place of the marked word. English only. Never hangs: 4 s, then "No other words found".
    func otherWords(_ text: String) {
        let word = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let shown = panel.model
        let mine = acts
        shown.update("otherWords") { $0.busy = true; $0.word = "Looking up…" }
        model.log("other words | asked | chars=\(word.count)")
        Task { @MainActor [weak self] in
            var words: [String] = []
            if let url = OtherWords.url(for: word) {
                // 4 seconds for the whole answer, not only between its pieces; nothing is kept on disk.
                let config = URLSessionConfiguration.ephemeral
                config.timeoutIntervalForRequest = 4
                config.timeoutIntervalForResource = 4
                var req = URLRequest(url: url)
                req.setValue("AMS Text Mate (Mac)", forHTTPHeaderField: "User-Agent")
                if let (data, resp) = try? await URLSession(configuration: config).data(for: req), (resp as? HTTPURLResponse)?.statusCode == 200 {
                    words = OtherWords.parse(data, asked: word)
                }
            }
            // The list was closed or shows something else by now: nothing to do.
            guard let self, self.panel.model === shown, self.panel.isVisible,
                  shown.lines.first(where: { $0.id == "otherWords" })?.busy == true else { return }
            self.model.log("other words | found=\(words.count)")
            // Another line was picked meanwhile (a translation, the lexicon): its result stays, the words are dropped.
            guard self.acts == mine else {
                shown.update("otherWords") { $0.busy = false; $0.word = ButtonID.otherWords.word }
                return
            }
            guard !words.isEmpty else {
                shown.update("otherWords") { $0.busy = false; $0.word = "No other words found" }
                return
            }
            self.panel.swap(lines: words.enumerated().map { i, w in
                BarLine(id: "guess\(i)", button: .otherWords, symbol: "arrow.turn.down.right", word: w, isGuess: true, number: i + 1)
            })
        }
    }

    /// The entry the Lexicon line shows now: a click opens it in Text Mate's own Lexicon window.
    private var lexiconShown: (entry: Lexicon.Entry, lang: String, picture: NSImage?)?

    /// Lexicon: the encyclopedia's (Wikipedia's) short entry in the list. Everything stays in Text Mate — never the browser.
    /// Swedish-looking text asks Swedish Wikipedia first, everything else English first. First the exact words; then
    /// Wikipedia's own search (read by the app) for the best article ("pets" → Pet). Nothing → "Not in the lexicon".
    /// Never hangs: each ask 4 s, all together at most 10 s.
    func lexicon(_ text: String) {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let swedish = recognizer.dominantLanguage == .swedish || text.contains { "åäöÅÄÖ".contains($0) }
        let langs = swedish ? ["sv", "en"] : ["en", "sv"]
        let shown = panel.model
        lexiconShown = nil
        shown.update("lexicon") { $0.busy = true; $0.word = "Looking up…" }
        model.log("lexicon | asked | chars=\(text.count)")
        let end = Date().addingTimeInterval(10)
        func get(_ url: URL?) async -> Data? {
            guard let url, Date() < end else { return nil }
            var req = URLRequest(url: url, timeoutInterval: 4)
            req.setValue("AMS Text Mate (Mac)", forHTTPHeaderField: "User-Agent")
            guard let (data, resp) = try? await URLSession.shared.data(for: req),
                  (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return data
        }
        Task { @MainActor [weak self] in
            var found: (Lexicon.Entry, String)?
            var how = "exact"
            for lang in langs where found == nil {
                if let d = await get(Lexicon.summaryURL(text, lang: lang)), let e = Lexicon.parse(d) { found = (e, lang) }
            }
            for lang in langs where found == nil {
                guard let d = await get(Lexicon.searchAPIURL(text, lang: lang)) else { continue }
                for title in Lexicon.parseSearch(d) where found == nil {
                    if let d2 = await get(Lexicon.summaryURL(title, lang: lang)), let e = Lexicon.parse(d2) { found = (e, lang); how = "search" }
                }
            }
            guard shown.lines.first(where: { $0.id == "lexicon" })?.busy == true else { return }
            guard let (e, lang) = found else {
                shown.update("lexicon") { $0.busy = false; $0.word = "Not in the lexicon" }
                self?.model.log("lexicon | nothing found")
                return
            }
            self?.lexiconShown = (e, lang, nil)
            let cut = e.text.count > 200 ? String(e.text.prefix(200)) + "…" : e.text
            shown.update("lexicon") {
                $0.busy = false; $0.word = "Lexicon"; $0.answer = cut; $0.copyText = e.text
                $0.note = "Click opens the article"
            }
            self?.model.log("lexicon | entry shown | lang=\(lang) | \(how) | picture=\(e.picture != nil)")
            // The picture comes after the words, so the entry never waits for it; none in 4 s = none.
            if let pic = e.picture {
                let req = URLRequest(url: pic, timeoutInterval: 4)
                if let (data, _) = try? await URLSession.shared.data(for: req), let img = NSImage(data: data) {
                    shown.update("lexicon") { $0.picture = img }
                    if self?.lexiconShown?.entry == e { self?.lexiconShown?.picture = img }
                }
            }
        }
    }

    /// Translates in the list. `flipped` = the other way round (the swap button): Swedish ↔ English.
    func translate(_ text: String, flipped: Bool) {
        guard var way = translateWay(text) else {
            model.log("translate | language not recognised | chars=\(text.count)")
            panel.model.update("translate") { $0.word = "Language not recognised" }
            return
        }
        if flipped { way = (way.target, way.source) }
        model.log("translate | from=\(way.source) to=\(way.target) | flipped=\(flipped) | chars=\(text.count)")
        let shown = panel.model
        shown.translateText = text
        shown.update("translate") { $0.busy = true; $0.answer = nil; $0.copyText = nil; $0.word = "Translating…" }
        let source = Locale.Language(identifier: way.source), target = Locale.Language(identifier: way.target)
        Task { @MainActor [weak self] in
            // Only languages already on this Mac: anything else would put up the Mac's own download window.
            guard await LanguageAvailability().status(from: source, to: target) == .installed else {
                shown.update("translate") { $0.busy = false; $0.word = "Language not on this Mac" }
                self?.model.log("translate | language pair not installed")
                return
            }
            shown.translation = TranslationSession.Configuration(source: source, target: target)
        }
        // Never left hanging: no answer after 8 seconds says so.
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            guard shown.lines.first(where: { $0.id == "translate" })?.busy == true else { return }
            shown.update("translate") { $0.busy = false; $0.word = "No translation" }
            self?.model.log("translate | gave up after 8 s")
        }
    }

    /// English goes to Swedish, everything else to English (rule: `TranslateWay`).
    private func translateWay(_ text: String) -> (source: String, target: String)? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(t)
        let detected = recognizer.dominantLanguage?.rawValue
        func good(_ language: String) -> Bool {
            var count = 0
            let wrong = NSSpellChecker.shared.checkSpelling(of: t, startingAt: 0, language: language, wrap: false, inSpellDocumentWithTag: 0, wordCount: &count)
            return wrong.location == NSNotFound
        }
        let short = t.count <= TranslateWay.shortLength
        return TranslateWay.way(detected: detected, short: short, goodSwedish: short && good("sv"), goodEnglish: short && good("en"))
    }

    /// PARAGON only takes the text when it is already running: a closed PARAGON is started first,
    /// and the text follows once it is up (a link sent during its start-up is lost).
    private func sendToParagon(_ url: URL?) {
        guard let url else { return }
        let id = "com.schabbauer.AMSPara"
        if !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty { open(url); return }
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { open(url); return }
        model.log("paragon | not running, starting it first")
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        NSWorkspace.shared.openApplication(at: app, configuration: config) { _, _ in
            // Wait until it is up (at most 15 s), then give it a moment to be ready for the link.
            DispatchQueue.global().async {
                for _ in 0..<30 {
                    if !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty { break }
                    Thread.sleep(forTimeInterval: 0.5)
                }
                Thread.sleep(forTimeInterval: 2.5)
                DispatchQueue.main.async { self.open(url) }
            }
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
