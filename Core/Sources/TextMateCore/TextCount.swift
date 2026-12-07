import Foundation

/// Words and letters of a longer marked text.
public enum TextCount {
    public static func answer(_ text: String) -> String? {
        let words = text.split(whereSeparator: { $0.isWhitespace }).count
        guard words >= 5 else { return nil }
        let letters = text.filter { !$0.isWhitespace && !$0.isNewline }.count
        return "\(words) words · \(letters) letters"
    }
}
