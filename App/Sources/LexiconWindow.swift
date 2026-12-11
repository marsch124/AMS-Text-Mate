import AppKit
import SwiftUI
import TextMateCore

/// The Lexicon window: the whole Wikipedia article inside Text Mate — the browser is never opened by itself.
/// Opens with the short entry at once, then the whole article follows. Escape or Done closes it.
@MainActor
final class LexiconWindow {
    private static var window: NSWindow?

    static func show(entry: Lexicon.Entry, lang: String, picture: NSImage?, log: @escaping (String) -> Void) {
        let model = LexiconModel(entry: entry, lang: lang, picture: picture)
        let view = LexiconView(model: model, close: { window?.orderOut(nil) })
        if let w = window {
            w.contentViewController = NSHostingController(rootView: view)
        } else {
            let w = NSWindow(contentViewController: NSHostingController(rootView: view))
            w.styleMask = [.titled, .closable, .resizable]
            w.isReleasedWhenClosed = false
            w.setContentSize(NSSize(width: 520, height: 600))
            w.center()
            window = w
        }
        window?.title = "Lexicon · " + entry.title
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
        log("lexicon | window opened | lang=\(lang)")
        model.load(log: log)
    }
}

@MainActor
final class LexiconModel: ObservableObject {
    let entry: Lexicon.Entry
    let lang: String
    let picture: NSImage?
    @Published var blocks: [Lexicon.Block] = []
    @Published var loading = true
    @Published var copied = false

    init(entry: Lexicon.Entry, lang: String, picture: NSImage?) {
        self.entry = entry; self.lang = lang; self.picture = picture
    }

    /// The whole article; if it does not come within 6 s, the short entry stays and the window says so.
    func load(log: @escaping (String) -> Void) {
        Task { @MainActor in
            defer { loading = false }
            guard let url = Lexicon.articleAPIURL(title: entry.title, lang: lang) else { return }
            var req = URLRequest(url: url, timeoutInterval: 6)
            req.setValue("AMS Text Mate (Mac)", forHTTPHeaderField: "User-Agent")
            guard let (data, _) = try? await URLSession.shared.data(for: req), let text = Lexicon.parseArticle(data) else {
                log("lexicon | whole article did not come"); return
            }
            blocks = Lexicon.blocks(text)
            log("lexicon | whole article shown | blocks=\(blocks.count)")
        }
    }

    var allText: String {
        blocks.isEmpty ? entry.text : blocks.map(\.text).joined(separator: "\n\n")
    }
}

struct LexiconView: View {
    @ObservedObject var model: LexiconModel
    let close: () -> Void
    private var colour: Color { Palette.group(.lookUp) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                if let p = model.picture {
                    Image(nsImage: p).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: 48, height: 48).clipShape(RoundedRectangle(cornerRadius: 6))
                } else {
                    Image(systemName: "books.vertical").font(.system(size: 22)).foregroundStyle(colour).frame(width: 48, height: 48)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.entry.title).font(.title3.weight(.semibold)).foregroundStyle(colour)
                    Text("Wikipedia (\(model.lang))").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if model.blocks.isEmpty {
                        Text(model.entry.text).font(.body.weight(.light))
                        if model.loading {
                            HStack(spacing: 6) { ProgressView().controlSize(.small); Text("Loading the whole article…") }
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("Only the short entry could be loaded.").font(.caption).foregroundStyle(.secondary)
                        }
                    } else {
                        ForEach(Array(model.blocks.enumerated()), id: \.offset) { _, b in
                            if b.heading {
                                Text(b.text).font(.headline).foregroundStyle(colour).padding(.top, 6)
                            } else {
                                Text(b.text).font(.body.weight(.light))
                            }
                        }
                    }
                }
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .accessibilityIdentifier("lexicon.article")
            }
            Divider()
            HStack(spacing: 8) {
                Button {
                    if let url = model.entry.page { NSWorkspace.shared.open(url) }
                } label: { Label("Open in browser", systemImage: "safari") }
                    .buttonStyle(.link).font(.caption).focusable(false).disabled(model.entry.page == nil)
                Spacer()
                Button {
                    let pb = NSPasteboard.general; pb.clearContents(); pb.setString(model.allText, forType: .string)
                    model.copied = true
                } label: { Label(model.copied ? "Copied" : "Copy", systemImage: model.copied ? "checkmark" : "doc.on.doc") }
                    .accessibilityIdentifier("lexicon.copy")
                Button("Done", action: close)
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(.borderedProminent).tint(colour)
                    .accessibilityIdentifier("lexicon.done")
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
        }
        .frame(minWidth: 380, minHeight: 320)
    }
}
