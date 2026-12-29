import Foundation

public enum Outgoing {
    private static let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    private static func encode(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
    }

    public static func oneLine(_ s: String) -> String {
        s.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    }

    public static func paragon(_ s: String) -> URL? {
        URL(string: "amspara://capture?text=\(encode(oneLine(s)))&target=inbox")
    }

    public static func calendar(_ s: String) -> URL? {
        URL(string: "amscalendarmenu://new?text=\(encode(s.trimmingCharacters(in: .whitespacesAndNewlines)))")
    }

    public static func search(_ s: String) -> URL? {
        URL(string: "https://www.google.com/search?q=\(encode(oneLine(s)))")
    }

    public static func youtube(_ s: String) -> URL? {
        URL(string: "https://www.youtube.com/results?search_query=\(encode(oneLine(s)))")
    }

    /// Google's picture search.
    public static func images(_ s: String) -> URL? {
        URL(string: "https://www.google.com/search?tbm=isch&q=\(encode(oneLine(s)))")
    }

    /// The most text handed to Claude: its link cuts the question at about 14 000 letters.
    public static let claudeLimit = 12_000

    /// A new chat in the Claude app with the marked text in the question box, not yet sent (line breaks kept).
    public static func askClaude(_ s: String) -> URL? {
        let text = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        return URL(string: "claude://claude.ai/new?q=\(encode(String(text.prefix(claudeLimit))))")
    }
}
