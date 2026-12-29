import AppKit
import SwiftUI
import Translation
import TextMateCore

/// One line of the list.
struct BarLine: Identifiable {
    let id: String
    let button: ButtonID
    var symbol: String
    var word: String
    /// An answer that stands in the list (a sum, a conversion, a translation). A click copies it.
    var answer: String?
    /// What a click puts on the clipboard, when it differs from what the line shows.
    var copyText: String?
    /// A column answer (times, sums): each of its lines stays on one line and shrinks a little before it would wrap.
    var tight = false
    /// A quiet line under the answer that is not copied ("in 4 h 10 min").
    var note: String?
    /// What the button hands on, when it differs from the marked text (Calendar: the time in the Mac's own zone).
    var sendText: String?
    /// Lexicon: the article's small picture, shown left of the answer.
    var picture: NSImage?
    /// A spelling suggestion: a click replaces the marked word with `word`.
    var isGuess = false
    var busy = false
    var copied = false
    /// The number key that picks this line (1–9), or none.
    var number: Int?
    /// The button's own letter key (P, C, T, D, U, L…): shown instead of a number, as "⌥C".
    var letter: String?
}

final class BarModel: ObservableObject {
    @Published var lines: [BarLine] = []
    @Published var over: String?
    /// The line just picked by its number key: it lights up for a moment.
    @Published var flash: String?
    /// Set to start a translation of `translateText`.
    @Published var translation: TranslationSession.Configuration?
    var translateText = ""
    var tap: (BarLine) -> Void = { _ in }
    var resized: () -> Void = {}
    /// The small gear at the foot of the list: close the list, open Settings.
    var openSettings: () -> Void = {}
    /// The swap button on the Translate answer: translate the other way.
    var flip: () -> Void = {}
    /// The list shows this many lines in its first column; the rest wait in a second column to the right (the "More" switch).
    static let firstColumn = 5
    @Published var expanded = false

    /// The list's height changed: fit the window once SwiftUI has laid the new lines out.
    func refitSoon() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { self.resized() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { self.resized() }
    }

    func update(_ id: String, _ change: (inout BarLine) -> Void) {
        guard let i = lines.firstIndex(where: { $0.id == id }) else { return }
        change(&lines[i])
        refitSoon()
    }
}

struct BarList: View {
    @ObservedObject var model: BarModel

    var body: some View {
        let first = Array(model.lines.prefix(BarModel.firstColumn))
        let rest = Array(model.lines.dropFirst(BarModel.firstColumn))
        return HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(first) { line in row(line, number: line.number) }
                HStack {
                    if !rest.isEmpty {
                        HStack(spacing: 3) {
                            if model.expanded { Image(systemName: "chevron.left") }
                            Text(model.expanded ? "Less" : "More")
                            if !model.expanded { Image(systemName: "chevron.right") }
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(model.over == "more" ? Color.primary : Color.secondary)
                        .padding(.horizontal, 6).frame(height: 16).contentShape(Rectangle())
                        .onHover { inside in
                            if inside { model.over = "more" } else if model.over == "more" { model.over = nil }
                        }
                        .onTapGesture { model.expanded.toggle(); model.refitSoon() }
                        .help(model.expanded ? "Hide the second column" : "Show \(rest.count) more")
                        .accessibilityIdentifier("bar.more")
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "gearshape").font(.system(size: 11, weight: .medium))
                        .foregroundStyle(model.over == "gear" ? Color.primary : Color.secondary)
                        .frame(width: 22, height: 16).contentShape(Rectangle())
                        .onHover { inside in
                            if inside { model.over = "gear" } else if model.over == "gear" { model.over = nil }
                        }
                        .onTapGesture { model.openSettings() }
                        .help("Settings")
                        .accessibilityIdentifier("bar.gear")
                }
                .padding(.horizontal, 8).padding(.top, 1)
            }
            .frame(width: 264)
            if model.expanded && !rest.isEmpty {
                Rectangle().fill(Palette.edge).frame(width: 0.5).padding(.vertical, 4)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(rest) { line in row(line, number: line.number) }
                }
                .frame(width: 264, alignment: .topLeading)
            }
        }
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 10).fill(Palette.plate))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.edge, lineWidth: 0.5))
        .padding(1)
        .translationTask(model.translation) { session in
            let text = model.translateText
            do {
                let answer = try await session.translate(text)
                await MainActor.run {
                    model.update("translate") {
                        $0.busy = false
                        let one = !text.contains(where: { $0.isWhitespace })
                        $0.answer = one ? "\(text) → \(answer.targetText)" : answer.targetText
                        $0.copyText = answer.targetText
                    }
                    AppModel.shared.log("translate | ok | chars=\(answer.targetText.count)")
                }
            } catch {
                await MainActor.run {
                    model.update("translate") { $0.busy = false; $0.word = "No translation" }
                    AppModel.shared.log("translate | failed | \(error.localizedDescription)")
                }
            }
        }
    }

    private func row(_ line: BarLine, number: Int?) -> some View {
        let colour = Palette.group(line.button.group)
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Group {
                if line.copied { Image(systemName: "checkmark") }
                else if line.busy { Image(systemName: "ellipsis") }
                else { Image(systemName: line.symbol) }
            }
            .font(.system(size: 14, weight: .medium)).foregroundStyle(colour).frame(width: 22)
            if line.copied {
                Text("Copied").font(.system(size: 14)).foregroundStyle(colour)
            } else if let answer = line.answer, line.tight {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(answer.components(separatedBy: "\n").enumerated()), id: \.offset) { _, part in
                        Text(part).font(.system(size: 14, weight: .medium)).foregroundStyle(.primary)
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                    if let note = line.note {
                        Text(note).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                            .accessibilityIdentifier("bar.\(line.id).note")
                    }
                }
            } else if let answer = line.answer {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(alignment: .top, spacing: 8) {
                        if let picture = line.picture {
                            Image(nsImage: picture).resizable().aspectRatio(contentMode: .fill)
                                .frame(width: 36, height: 36).clipShape(RoundedRectangle(cornerRadius: 5))
                                .accessibilityIdentifier("bar.\(line.id).picture")
                        }
                        // Lexicon reads like a small note: thin, smaller, at most 4 lines. Other answers stay as they were.
                        let lexicon = line.button == .lexicon
                        Text(answer).font(.system(size: lexicon ? 11 : 14, weight: lexicon ? .light : .medium)).foregroundStyle(.primary)
                            .lineLimit(lexicon ? 4 : 8).fixedSize(horizontal: false, vertical: true)
                    }
                    if let note = line.note {
                        Text(note).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                            .accessibilityIdentifier("bar.\(line.id).note")
                    }
                }
            } else {
                Text(line.word).font(.system(size: 14)).foregroundStyle(.primary).lineLimit(1)
            }
            if let key = line.letter ?? number.map(String.init) {
                // The keys that pick the line: Option + its letter, or Control + Option + its number
                // (plain typing replaces the marked text). Right beside the words, so the eye finds it
                // (0.3.4; before at the far right), and soft: the line's colour on a light wash of it.
                let mark = line.letter.map { ListKeys.label(letter: $0) } ?? number.map { ListKeys.label(number: $0) } ?? key
                let words = line.letter.map { ListKeys.words(letter: $0) } ?? number.map { ListKeys.words(number: $0) } ?? key
                Text(mark).font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(colour)
                    .padding(.horizontal, 5).frame(height: 17)
                    .background(Capsule().fill(colour.opacity(Palette.keyWash)))
                    .fixedSize()
                    .help("\(words) picks this line")
                    .accessibilityIdentifier("bar.number.\(key)")
            }
            Spacer(minLength: 0)
            if line.id == "translate", line.answer != nil, !line.copied {
                Image(systemName: "arrow.left.arrow.right").font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(model.over == "flip" ? Color.primary : colour)
                    .frame(width: 22, height: 20).contentShape(Rectangle())
                    .onHover { inside in
                        if inside { model.over = "flip" } else if model.over == "flip" { model.over = nil }
                    }
                    .onTapGesture { model.flip() }
                    .help("Translate the other way")
                    .accessibilityIdentifier("bar.flip")
            }
        }
        .padding(.vertical, 4).padding(.horizontal, 10)
        .frame(minHeight: 26)
        .background(RoundedRectangle(cornerRadius: 5).fill(colour.opacity(model.flash == line.id ? 0.4 : model.over == line.id ? 0.16 : 0)).padding(.horizontal, 4))
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { model.over = line.id } else if model.over == line.id { model.over = nil }
        }
        .onTapGesture { model.tap(line) }
        .accessibilityIdentifier("bar.\(line.id)")
        .help(line.answer != nil ? "Click to copy" : "")
    }
}

/// A view that takes the very first click, though its window never becomes the active one.
final class FirstClickHost<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// The small list at the marked text. It never takes the keyboard and never makes this app the active one,
/// so the marked text stays marked in the app in front.
final class BarPanel: NSPanel {
    private(set) var model = BarModel()
    private var host: NSView?
    /// True when the list sits above the text: it then grows upwards and its bottom edge stays put.
    private var growsUp = true

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 266, height: 100),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        hidesOnDeactivate = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovable = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    private static func screenFrame(for anchor: CGRect) -> CGRect {
        let mid = NSPoint(x: anchor.midX, y: anchor.midY)
        return (NSScreen.screens.first { $0.frame.contains(mid) } ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
    }

    private var lastAnchor = CGRect.zero
    private var lastTap: (BarLine) -> Void = { _ in }
    /// Told how many lines are up whenever the list comes up, changes or goes away (0).
    var onShown: ([Int], [String]) -> Void = { _, _ in }
    var onSettings: () -> Void = {}
    var onFlip: () -> Void = {}

    /// Other lines at the same marked text (spelling suggestions).
    func swap(lines: [BarLine]) {
        show(lines: lines, anchor: lastAnchor, appearance: appearance, tap: lastTap)
    }

    func show(lines: [BarLine], anchor: CGRect, appearance: NSAppearance? = nil, tap: @escaping (BarLine) -> Void) {
        lastAnchor = anchor
        lastTap = tap
        model = BarModel()
        model.lines = lines
        // The second column is open from the start.
        model.expanded = lines.count > BarModel.firstColumn
        model.tap = tap
        model.flip = { [weak self] in self?.onFlip() }
        model.openSettings = { [weak self] in self?.onSettings() }
        model.resized = { [weak self] in self?.refit() }
        let h = FirstClickHost(rootView: BarList(model: model))
        host = h
        self.appearance = appearance
        contentView = h
        let size = h.fittingSize
        let screen = Self.screenFrame(for: anchor)
        let place = BarPlace.origin(size: size, anchor: anchor, screen: screen)
        growsUp = place.above
        setFrame(NSRect(origin: place.origin, size: size), display: true)
        invalidateShadow()
        orderFrontRegardless()
        onShown(lines.compactMap(\.number), lines.compactMap(\.letter))
    }

    /// The list changed its height (an answer arrived): keep the edge next to the text where it is.
    private func refit() {
        guard isVisible, let h = host else { return }
        h.layoutSubtreeIfNeeded()
        let size = h.fittingSize
        var f = frame
        guard abs(size.height - f.height) > 0.5 || abs(size.width - f.width) > 0.5 else { return }
        // Above the text the bottom edge stays; below the text the top edge stays.
        if !growsUp { f.origin.y = f.maxY - size.height }
        f.size = size
        let screen = Self.screenFrame(for: f)
        f.origin.y = min(max(f.origin.y, screen.minY + 6), screen.maxY - size.height - 4)
        setFrame(f, display: true)
        invalidateShadow()
    }

    func hide() {
        if isVisible { orderOut(nil) }
        onShown([], [])
    }
}
