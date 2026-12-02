import Foundation

public enum Links {
    private static let fileExtensions: Set<String> = [
        "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "md", "rtf", "csv", "json", "xml",
        "jpg", "jpeg", "png", "gif", "heic", "svg", "zip", "mp3", "mp4", "mov", "wav", "swift", "py",
        "js", "html", "htm", "css", "sh", "rs", "pages", "numbers", "key", "log", "dmg", "app",
    ]

    public static func find(in s: String) -> [URL] {
        var seen = Set<String>(), out: [URL] = []
        for raw in s.split(whereSeparator: { $0.isWhitespace }) {
            guard let url = link(from: String(raw)), seen.insert(url.absoluteString).inserted else { continue }
            out.append(url)
        }
        return out
    }

    private static func link(from raw: String) -> URL? {
        var t = raw
        let lead = CharacterSet(charactersIn: "([<\"'“‘")
        let trail = CharacterSet(charactersIn: ".,);:!?]>\"'”’")
        while let f = t.unicodeScalars.first, lead.contains(f) { t.removeFirst() }
        while let l = t.unicodeScalars.last, trail.contains(l) { t.removeLast() }
        guard !t.isEmpty else { return nil }
        let lower = t.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") {
            guard let u = URL(string: t), let h = u.host, !h.isEmpty else { return nil }
            return u
        }
        if lower.hasPrefix("mailto:") { return nil }
        // host = up to the first / ? #
        let cut = t.firstIndex(where: { "/?#".contains($0) }) ?? t.endIndex
        var host = String(t[..<cut])
        let rest = t[cut...]
        if host.contains("@") { return nil }
        if let colon = host.lastIndex(of: ":"), host[host.index(after: colon)...].allSatisfy({ $0.isASCII && $0.isNumber }),
           host.index(after: colon) < host.endIndex {
            host = String(host[..<colon])
        }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard labels.count >= 2 else { return nil }
        for l in labels {
            guard !l.isEmpty, !l.hasPrefix("-"), !l.hasSuffix("-"),
                  l.allSatisfy({ ($0.isASCII && ($0.isLetter || $0.isNumber)) || $0 == "-" }) else { return nil }
        }
        let tld = labels.last!.lowercased()
        guard (2...6).contains(tld.count), tld.allSatisfy({ $0.isASCII && $0.isLetter }) else { return nil }
        let www = labels[0].lowercased() == "www"
        if rest.isEmpty && !www && fileExtensions.contains(tld) { return nil }
        return URL(string: "https://" + t)
    }
}
