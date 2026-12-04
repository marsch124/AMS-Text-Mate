import Foundation

public enum ButtonGroup: String, CaseIterable, Sendable {
    case edit, lookUp, workOut, sendTo
}

public enum ButtonID: String, CaseIterable, Codable, Sendable {
    case pastePlain, uppercase, lowercase, sortLines, spelling
    case search, openLink, translate, dictionary, revealInFinder
    case calculate, convert, currency
    case paragon, calendar
    case worldClock

    public var word: String {
        switch self {
        case .pastePlain: return "Paste plain"
        case .uppercase: return "UPPER"
        case .lowercase: return "lower"
        case .sortLines: return "Sort lines"
        case .spelling: return "Spelling"
        case .search: return "Search"
        case .openLink: return "Open link"
        case .translate: return "Translate"
        case .dictionary: return "Dictionary"
        case .revealInFinder: return "Reveal in Finder"
        case .calculate: return "Calculate"
        case .convert: return "Convert"
        case .currency: return "In kronor"
        case .paragon: return "PARAGON"
        case .calendar: return "Calendar"
        case .worldClock: return "Time zones"
        }
    }

    public var symbol: String {
        switch self {
        case .pastePlain: return "doc.on.clipboard"
        case .uppercase: return "characters.uppercase"
        case .lowercase: return "characters.lowercase"
        case .sortLines: return "arrow.up.arrow.down"
        case .spelling: return "textformat.abc.dottedunderline"
        case .search: return "magnifyingglass"
        case .openLink: return "link"
        case .translate: return "translate"
        case .dictionary: return "character.book.closed"
        case .revealInFinder: return "folder"
        case .calculate: return "equal.circle"
        case .convert: return "arrow.left.arrow.right"
        case .currency: return "swedishkronasign.circle"
        case .paragon: return "tray.and.arrow.down"
        case .calendar: return "calendar.badge.plus"
        case .worldClock: return "globe"
        }
    }

    public var group: ButtonGroup {
        switch self {
        case .pastePlain, .uppercase, .lowercase, .sortLines, .spelling: return .edit
        case .search, .openLink, .translate, .dictionary, .revealInFinder: return .lookUp
        case .calculate, .convert, .currency, .worldClock: return .workOut
        case .paragon, .calendar: return .sendTo
        }
    }
}

public extension ButtonID {
    /// A button's own letter key, shown in the list instead of a number. The others use their number (1–9).
    var letter: String? {
        switch self {
        case .paragon: return "P"
        case .calendar: return "C"
        case .translate: return "T"
        case .dictionary: return "D"
        case .uppercase: return "U"
        case .lowercase: return "L"
        case .worldClock: return "W"
        default: return nil
        }
    }
}
