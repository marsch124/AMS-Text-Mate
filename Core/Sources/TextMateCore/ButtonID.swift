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
    case dateInfo, addUp, percent, vat, count
    case tidy
    case map, parcel, speak
    case newMail
    case lexicon
    case youtube, images, askClaude, cleanLink, collect, otherWords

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
        case .dateInfo: return "Date"
        case .addUp: return "Add up"
        case .percent: return "Percent"
        case .vat: return "VAT"
        case .count: return "Count"
        case .tidy: return "Tidy up"
        case .map: return "Map"
        case .parcel: return "Track parcel"
        case .speak: return "Read aloud"
        case .newMail: return "New mail"
        case .lexicon: return "Lexicon"
        case .youtube: return "YouTube"
        case .images: return "Images"
        case .askClaude: return "Ask Claude"
        case .cleanLink: return "Clean link"
        case .collect: return "Collect"
        case .otherWords: return "Other words"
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
        case .dateInfo: return "calendar"
        case .addUp: return "sum"
        case .percent: return "percent"
        case .vat: return "banknote"
        case .count: return "textformat.123"
        case .tidy: return "paragraphsign"
        case .map: return "map"
        case .parcel: return "shippingbox"
        case .speak: return "speaker.wave.2"
        case .newMail: return "envelope"
        case .lexicon: return "books.vertical"
        case .youtube: return "play.rectangle"
        case .images: return "photo"
        case .askClaude: return "bubble.left.and.text.bubble.right"
        case .cleanLink: return "scissors"
        case .collect: return "plus.square.on.square"
        case .otherWords: return "arrow.left.arrow.right.square"
        }
    }

    public var group: ButtonGroup {
        switch self {
        case .pastePlain, .uppercase, .lowercase, .sortLines, .spelling, .tidy, .cleanLink, .collect, .otherWords: return .edit
        case .search, .openLink, .translate, .dictionary, .lexicon, .revealInFinder, .map, .parcel, .speak, .youtube, .images, .askClaude: return .lookUp
        case .calculate, .convert, .currency, .worldClock, .dateInfo, .addUp, .percent, .vat, .count: return .workOut
        case .paragon, .calendar, .newMail: return .sendTo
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
        case .map: return "M"
        case .speak: return "R"
        case .newMail: return "N"
        case .lexicon: return "X"
        case .search: return "S"
        case .youtube: return "Y"
        case .images: return "I"
        case .askClaude: return "A"
        case .otherWords: return "O"
        default: return nil
        }
    }
}
