import Foundation

/// The keys that pick a line while the list shows (0.3.3).
///
/// A plain letter or number is ordinary typing: it goes to the app in front, replaces the marked
/// text and closes the list. Before 0.3.3 the plain key picked the line, so typing a word that
/// began with C or P over a marked text made a calendar event or a PARAGON note instead.
///
/// - A line's **letter** counts only with Option held (⌥C).
/// - A line's **number** counts only with Control and Option held (⌃⌥3): on a Swedish keyboard
///   Option + a number types @ £ $ | [ ], which people do type over a marked text.
/// - **Escape** closes the list with nothing held.
public enum ListKeys {
    public enum Kind: Sendable { case escape, letter, number }

    /// What stands in a lettered line's small mark: "⌥C".
    public static func label(letter: String) -> String { "⌥" + letter }
    /// What stands in a numbered line's small mark: "⌃⌥3".
    public static func label(number: Int) -> String { "⌃⌥\(number)" }
    /// The same in words, for hover texts: "Option + C", "Control + Option + 3".
    public static func words(letter: String) -> String { "Option + " + letter }
    public static func words(number: Int) -> String { "Control + Option + \(number)" }

    /// True when a key press belongs to the list (it picks a line or closes the list), so the key
    /// watcher must not treat it as typing. `kind` is nil when the list does not hold this key.
    public static func belongsToList(_ kind: Kind?, option: Bool, command: Bool, control: Bool, shift: Bool) -> Bool {
        guard let kind, !command, !shift else { return false }
        switch kind {
        case .escape: return !option && !control
        case .letter: return option && !control
        case .number: return option && control
        }
    }
}
