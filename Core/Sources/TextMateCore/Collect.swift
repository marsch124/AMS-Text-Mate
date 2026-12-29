import Foundation

/// Collect: the marked text is added below what is already copied, so several markings can be pasted in one go.
public enum Collect {
    /// What is copied now, then the new piece on its own line. Nothing copied yet = the piece alone.
    public static func joined(copied: String, adding piece: String) -> String {
        let add = piece.trimmingCharacters(in: .whitespacesAndNewlines)
        var base = copied
        while let last = base.last, last.isNewline { base.removeLast() }
        if base.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return add }
        // Pressed twice on the same marking: the piece is not added a second time.
        if base == add || base.hasSuffix("\n" + add) { return base }
        return add.isEmpty ? base : base + "\n" + add
    }
}
