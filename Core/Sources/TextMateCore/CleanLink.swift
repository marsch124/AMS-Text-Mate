import Foundation

/// Clean link: a marked web link without its tracking parts ("?utm_source=…", "&fbclid=…").
public enum CleanLink {
    /// Parts that only tell the sender who clicked. Compared in lower case.
    private static let trackers: Set<String> = [
        "fbclid", "gclid", "gclsrc", "dclid", "gbraid", "wbraid", "msclkid", "yclid", "ttclid", "twclid", "li_fat_id",
        "mc_cid", "mc_eid", "igshid", "igsh", "_hsenc", "_hsmi", "hsctatracking", "mkt_tok", "vero_id", "vero_conv",
        "oly_anon_id", "oly_enc_id", "s_cid", "cmpid", "ref_src", "ref_url", "srsltid", "trk", "spm",
    ]
    /// "si" is a share mark only on these sites; elsewhere it may mean something.
    private static let shareMarkHosts = ["youtube.com", "youtu.be", "spotify.com"]
    /// Signs that end a sentence or a bracket, not the link (the same as the link finder leaves out).
    private static let trailing = CharacterSet(charactersIn: ".,);:!?]>\"'”’")

    static func isTracker(_ name: String, host: String) -> Bool {
        let n = name.lowercased()
        if n.hasPrefix("utm_") || trackers.contains(n) { return true }
        if n == "si" { return shareMarkHosts.contains { host == $0 || host.hasSuffix("." + $0) } }
        return false
    }

    /// The marking with its link's tracking parts cut out, or nil when it is not exactly one http(s) link or has none.
    /// The text itself is cut, never rebuilt: every other part keeps its order and its exact signs. Spaces and line
    /// breaks round the link, and a sentence's last sign after it ("." or ")"), stay where they were.
    public static func clean(_ text: String) -> String? {
        pieces(text).map { $0.lead + $0.link + $0.signs + $0.tail }
    }

    /// The clean link alone, without the spaces and sentence signs round it: what goes on the clipboard.
    public static func link(_ text: String) -> String? { pieces(text)?.link }

    private static func pieces(_ text: String) -> (lead: String, link: String, signs: String, tail: String)? {
        let lead = String(text.prefix(while: { $0.isWhitespace }))
        var core = String(text.dropFirst(lead.count))
        var tail = ""
        while let last = core.last, last.isWhitespace { tail.insert(core.removeLast(), at: tail.startIndex) }
        var signs = ""
        while let last = core.unicodeScalars.last, trailing.contains(last) { signs.insert(core.removeLast(), at: signs.startIndex) }

        let lower = core.lowercased()
        guard lower.hasPrefix("http://") || lower.hasPrefix("https://"), !core.contains(where: { $0.isWhitespace }) else { return nil }
        // address ? query # rest
        var rest = ""
        if let hash = core.firstIndex(of: "#") { rest = String(core[hash...]); core = String(core[..<hash]) }
        guard let mark = core.firstIndex(of: "?") else { return nil }
        let address = String(core[..<mark])
        let query = String(core[core.index(after: mark)...])
        // The site's name: between "//" and the next "/", without a name-and-password part or a port.
        var host = address.components(separatedBy: "//").dropFirst().first?.split(separator: "/").first.map(String.init) ?? ""
        if let at = host.lastIndex(of: "@") { host = String(host[host.index(after: at)...]) }
        if let colon = host.firstIndex(of: ":") { host = String(host[..<colon]) }
        host = host.lowercased()
        guard !host.isEmpty else { return nil }

        let parts = query.components(separatedBy: "&")
        let kept = parts.filter { part in
            let name = part.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
            return !isTracker(name.removingPercentEncoding ?? name, host: host)
        }
        guard kept.count < parts.count else { return nil }
        let cleaned = address + (kept.allSatisfy { $0.isEmpty } ? "" : "?" + kept.joined(separator: "&")) + rest
        return (lead, cleaned, signs, tail)
    }
}
