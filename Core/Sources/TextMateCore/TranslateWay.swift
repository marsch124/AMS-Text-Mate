import Foundation

/// Which way Translate goes. Everything goes to English — except English, which goes to Swedish.
public enum TranslateWay {
    /// `detected` = the language the Mac recognised (a code like "sv", "en", "de"), nil when it could not tell.
    /// For a short text the Mac's guess is weak, so the two spelling dictionaries decide first.
    /// nil = the language is not known: no translation is tried (the Mac would put up its own "choose a language" window).
    public static func way(detected: String?, short: Bool, goodSwedish: Bool, goodEnglish: Bool) -> (source: String, target: String)? {
        if short {
            if goodEnglish && !goodSwedish { return ("en", "sv") }
            if goodSwedish && !goodEnglish { return ("sv", "en") }
        }
        guard let d = detected?.lowercased(), !d.isEmpty, d != "und" else { return nil }
        if d.hasPrefix("en") { return ("en", "sv") }
        return (d, "en")
    }

    /// Up to this many letters a text counts as short.
    public static let shortLength = 25
}
