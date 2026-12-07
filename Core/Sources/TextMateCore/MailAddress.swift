import Foundation

public enum MailAddress {
    private static let pattern = "[A-Za-z0-9._%+\\-]+@[A-Za-z0-9\\-]+(?:\\.[A-Za-z0-9\\-]+)*\\.[A-Za-z]{2,}"

    public static func find(_ text: String) -> String? {
        guard text.count <= 120,
              let re = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = text as NSString
        let found = re.matches(in: text, range: NSRange(location: 0, length: ns.length))
            .map { ns.substring(with: $0.range).lowercased() }
        guard !found.isEmpty else { return nil }
        guard Set(found).count == 1, found.count == 1 else { return nil }
        return found[0]
    }

    public static func newMailURL(_ address: String) -> URL? {
        URL(string: "mailto:" + address)
    }
}
