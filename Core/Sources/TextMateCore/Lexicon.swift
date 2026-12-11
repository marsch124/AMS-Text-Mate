import Foundation

/// Lexicon: a short encyclopedia entry (Wikipedia) for a word or a name of up to four words.
public enum Lexicon {
    private static let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~()'")

    /// The term to look up: one line, without quotes or a full stop at the edges.
    public static func term(_ s: String) -> String {
        Outgoing.oneLine(s).trimmingCharacters(in: CharacterSet(charactersIn: " \"'“”‘’.,:;!?"))
    }

    /// Fits 1–4 words with at least one letter, at most 60 characters.
    public static func fits(_ s: String) -> Bool {
        let t = term(s)
        let words = t.split(separator: " ")
        return !t.isEmpty && t.count <= 60 && (1...4).contains(words.count) && t.contains { $0.isLetter }
    }

    /// Wikipedia's short summary of a page (follows redirects). `lang` = "en" or "sv".
    public static func summaryURL(_ s: String, lang: String) -> URL? {
        let title = term(s).replacingOccurrences(of: " ", with: "_")
        guard let enc = title.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        return URL(string: "https://\(lang).wikipedia.org/api/rest_v1/page/summary/\(enc)?redirect=true")
    }

    /// Wikipedia's search page, for when there is no single article.
    public static func searchURL(_ s: String, lang: String) -> URL? {
        guard let enc = term(s).addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        return URL(string: "https://\(lang).wikipedia.org/w/index.php?search=\(enc)")
    }

    public struct Entry: Equatable, Sendable {
        public let title: String
        public let text: String
        public let page: URL?
        /// The article's small picture (Wikipedia's thumbnail), when it has one.
        public let picture: URL?
    }

    /// Reads a summary answer. Nil for a "may refer to" page (disambiguation) or no text.
    public static func parse(_ data: Data) -> Entry? {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (o["type"] as? String) != "disambiguation",
              let text = (o["extract"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty
        else { return nil }
        let title = (o["title"] as? String) ?? ""
        let page = ((o["content_urls"] as? [String: Any])?["desktop"] as? [String: Any])?["page"] as? String
        let picture = (o["thumbnail"] as? [String: Any])?["source"] as? String
        return Entry(title: title, text: text, page: page.flatMap(URL.init(string:)), picture: picture.flatMap(URL.init(string:)))
    }

    private static let queryAllowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    /// Wikipedia's own search, read by the app (never the browser): the best article titles for the words.
    public static func searchAPIURL(_ s: String, lang: String) -> URL? {
        guard let enc = term(s).addingPercentEncoding(withAllowedCharacters: queryAllowed) else { return nil }
        return URL(string: "https://\(lang).wikipedia.org/w/api.php?action=query&list=search&srsearch=\(enc)&srlimit=3&srnamespace=0&format=json&formatversion=2")
    }

    /// The titles from a search answer, best first.
    public static func parseSearch(_ data: Data) -> [String] {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let hits = (o["query"] as? [String: Any])?["search"] as? [[String: Any]] else { return [] }
        return hits.compactMap { $0["title"] as? String }
    }

    /// The whole article as plain text (for the Lexicon window).
    public static func articleAPIURL(title: String, lang: String) -> URL? {
        guard let enc = title.addingPercentEncoding(withAllowedCharacters: queryAllowed) else { return nil }
        return URL(string: "https://\(lang).wikipedia.org/w/api.php?action=query&prop=extracts&explaintext=1&redirects=1&titles=\(enc)&format=json&formatversion=2")
    }

    public static func parseArticle(_ data: Data) -> String? {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let pages = (o["query"] as? [String: Any])?["pages"] as? [[String: Any]],
              let text = (pages.first?["extract"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return nil }
        return text
    }

    /// One block of an article: a heading ("== History ==") or a paragraph. Empty sections are left out.
    public struct Block: Equatable, Sendable {
        public let heading: Bool
        public let text: String
    }

    public static func blocks(_ article: String) -> [Block] {
        var out: [Block] = []
        for raw in article.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            if line.hasPrefix("=="), line.hasSuffix("==") {
                let name = line.trimmingCharacters(in: CharacterSet(charactersIn: "= "))
                if let last = out.last, last.heading { out.removeLast() }   // a heading with nothing under it
                if !name.isEmpty { out.append(Block(heading: true, text: name)) }
            } else {
                out.append(Block(heading: false, text: line))
            }
        }
        if let last = out.last, last.heading { out.removeLast() }
        return out
    }
}
