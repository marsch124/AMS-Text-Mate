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
}
