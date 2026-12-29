import Foundation

/// Other words: words with the same meaning, from the free word service Datamuse (English only, no account).
public enum OtherWords {
    /// As many as the list's first column holds, like the spelling suggestions.
    public static let most = 5

    /// The address that answers with words of the same meaning.
    public static func url(for word: String) -> URL? {
        let w = word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !w.isEmpty else { return nil }
        var parts = URLComponents(string: "https://api.datamuse.com/words")
        parts?.queryItems = [URLQueryItem(name: "rel_syn", value: w), URLQueryItem(name: "max", value: "12")]
        return parts?.url
    }

    /// The words in the service's answer, best first, at most `most`, never the asked word itself, no doubles.
    /// A word marked with a capital first letter gets its other words with one too.
    public static func parse(_ data: Data, asked: String) -> [String] {
        struct Hit: Decodable { let word: String }
        guard let hits = try? JSONDecoder().decode([Hit].self, from: data) else { return [] }
        let word = asked.trimmingCharacters(in: .whitespacesAndNewlines)
        let capital = word.first?.isUppercase == true
        var seen: Set<String> = [word.lowercased()], out: [String] = []
        for h in hits {
            let w = h.word.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !w.isEmpty, w.count <= 40, seen.insert(w.lowercased()).inserted else { continue }
            out.append(capital ? w.prefix(1).uppercased() + w.dropFirst() : w)
            if out.count == most { break }
        }
        return out
    }
}
