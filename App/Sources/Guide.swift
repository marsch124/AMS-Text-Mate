import SwiftUI
import AppKit
import TextMateCore

// "How it works" and "What's new" of AMS Text Mate. Everything to edit is in the lists of `GuideData`:
// `parts` (one picture and a few one-sentence lines per part), `signs` and `releases` (newest first).
// Pictures go in App/Resources/Guide/ as "<name>-day.png" and "<name>-night.png"; a missing picture simply does not show.

enum Guide {
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1"
    }
    static var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

/// Fixed colours for the guide (never teal or cyan). They change with day and night.
private enum GuideColour {
    private static func dynamic(day: NSColor, night: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? night : day })
    }
    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> NSColor {
        NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1)
    }
    static let guide = dynamic(day: rgb(88, 86, 214), night: rgb(125, 122, 255))      // indigo
    static let news = dynamic(day: rgb(255, 45, 85), night: rgb(255, 100, 130))       // pink
    static let green = dynamic(day: rgb(40, 160, 70), night: rgb(80, 205, 110))
    static let amber = dynamic(day: rgb(220, 140, 0), night: rgb(255, 180, 40))
    static let brown = dynamic(day: rgb(150, 100, 60), night: rgb(200, 150, 105))
}

// MARK: - The data

/// One line under a picture: one short sentence. A number ties it to the numbered circle on the picture.
struct GuideLine: Identifiable {
    let id = UUID()
    let number: Int?
    let text: String
    init(_ text: String) { number = nil; self.text = text }
    init(_ number: Int, _ text: String) { self.number = number; self.text = text }
}

/// One part of "How it works".
struct GuidePart: Identifiable {
    var id: String { title }
    let title: String
    let symbol: String
    let colour: Color
    /// The picture's name: "<name>-day.png" and "<name>-night.png" in the app. nil = no picture.
    let picture: String?
    let lines: [GuideLine]
    /// Numbered circles on the picture: number, and the place as 0…1 from the left and from the top.
    var marks: [(number: Int, x: Double, y: Double)] = []
}

/// A sign in "Signs in this app".
struct GuideSign: Identifiable {
    enum Sample {
        case symbol(String, Color)
        case words(String, Color)
        case capsule(String)
        case dot(Color)
    }
    let id = UUID()
    let sample: Sample
    let meaning: String
}

/// One version in "What's new": small headings, each with plain-word bullets.
struct Release: Identifiable {
    var id: String { version }
    let version: String
    let date: String
    let sections: [(heading: String, items: [String])]
    var closing: String? = nil
}

enum GuideData {
    static let parts: [GuidePart] = [
        GuidePart(title: "The list", symbol: "list.bullet", colour: Palette.group(.edit), picture: "guide-list", lines: [
            GuideLine("Mark text with the mouse in any app."),
            GuideLine("A small list of buttons appears just above the marked text."),
            GuideLine("One click on a line acts on the marked text."),
            GuideLine("Or press the letter or number on the right of a line: the line lights up and acts; Escape closes the list."),
            GuideLine("A button keeps its key whatever else the list shows: P PARAGON, C Calendar, T Translate, D Dictionary, U UPPER, L lower, W Time zones, M Map, R Read aloud, N New mail, X Lexicon; Search 3, Paste plain 8, Spelling 9."),
            GuideLine("The list shows only the buttons that fit the text."),
            GuideLine("Lexicon (X) shows a short encyclopedia entry (Wikipedia) with its picture for a word or a name of up to four words; a click opens the whole article in Text Mate's own window (Escape closes it)."),
            GuideLine("It goes away when you click elsewhere, press a key, scroll or switch app."),
            GuideLine("Press ⌃ ⌥ T to bring the list for the marked text, also after marking with the keyboard."),
            GuideLine("With the keyboard: hold Shift, mark with the arrow keys, let go of Shift."),
            GuideLine("Hold ⌘ while marking and the list stays away this one time."),
        ]),
        GuidePart(title: "Answers in the list", symbol: "equal.circle", colour: Palette.group(.workOut), picture: "guide-answers", lines: [
            GuideLine("Mark 3*45+12 and the line says = 147."),
            GuideLine("Mark 12 kg and the line says 26.5 lb."),
            GuideLine("Mark €79 and the line shows its value in Swedish kronor."),
            GuideLine("The answer stands in the list at once."),
            GuideLine("A click on it copies the answer; your text stays as it is."),
        ]),
        GuidePart(title: "Times and dates", symbol: "globe", colour: Palette.group(.workOut), picture: "guide-times", lines: [
            GuideLine("Mark \"December 7, 9 a.m.–5 p.m. Pacific\" and Time zones shows the whole span in your cities."),
            GuideLine("A small grey line under it says how long until then."),
            GuideLine("The Calendar line then names the time in your own time, like \"Calendar · Tue 03:00\"."),
            GuideLine("A click on it starts the new event at that time."),
            GuideLine("Times like \"9–5 pm ET\" and \"3 pm UTC+2\" work too."),
            GuideLine("Mark a date alone and Date shows its weekday, the days to go and the week number."),
        ]),
        GuidePart(title: "More answers and buttons", symbol: "sum", colour: Palette.group(.lookUp), picture: "guide-more", lines: [
            GuideLine("Mark lines that each hold a number and Add up shows the sum, the average and how many."),
            GuideLine("Percent works out \"15% of 240\"; VAT shows a krona amount without and with 25 % VAT."),
            GuideLine("Count shows the words and letters of a longer text."),
            GuideLine("Tidy up mends text copied from a PDF: broken lines, double spaces, split words."),
            GuideLine("Map opens an address, Track parcel opens the carrier's page, New mail starts a mail."),
            GuideLine("Read aloud reads the text in its own language; while it reads, the line says \"Stop reading\"."),
            GuideLine("Each new button can be switched off in Settings › Buttons."),
        ]),
        GuidePart(title: "Buttons", symbol: "square.grid.2x2", colour: Palette.group(.sendTo), picture: "guide-buttons", lines: [
            GuideLine("Settings › Buttons has all 26 buttons in four colours."),
            GuideLine("The switch beside a button shows it in the list or not."),
            GuideLine("The order is locked. Switch the lock off to drag the buttons into your order, then lock it again."),
            GuideLine("Eleven buttons have a letter key (P, C, T, D, U, L, W, M, R, N, X); the next ones keep a number key 1–9; the rest have none."),
            GuideLine("New buttons start at the end of your order, in the second column."),
        ]),
        GuidePart(title: "Apps where it stays away", symbol: "nosign", colour: Palette.group(.lookUp), picture: "guide-apps", lines: [
            GuideLine("Settings › Apps lists the apps where the list never appears."),
            GuideLine("To start with: Jump Desktop, Autodesk Fusion, Final Cut Pro and Motion."),
            GuideLine("Add an app, or remove one, as you like."),
            GuideLine("It also stays away in password fields."),
        ]),
        GuidePart(title: "Starting it and the permission", symbol: "lock.shield", colour: GuideColour.brown, picture: "guide-general", lines: [
            GuideLine("There is no Dock icon and no menu bar icon."),
            GuideLine("Open AMS Text Mate again (for example with Alfred) to get Settings."),
            GuideLine("Allow it once: System Settings › Privacy & Security › Accessibility › AMS Text Mate."),
            GuideLine("Without that, the Mac does not tell it which text is marked."),
            GuideLine("Settings › General switches the list on or off, and sets the key and Open at login."),
        ]),
        GuidePart(title: "Signs in this app", symbol: "signpost.right", colour: GuideColour.guide, picture: nil, lines: []),
    ]

    static let signs: [GuideSign] = [
        GuideSign(sample: .symbol("textformat", Palette.group(.edit)), meaning: "Blue: a button that edits the text."),
        GuideSign(sample: .symbol("magnifyingglass", Palette.group(.lookUp)), meaning: "Orange: a button that looks the text up."),
        GuideSign(sample: .symbol("equal.circle", Palette.group(.workOut)), meaning: "Green: a button that works something out."),
        GuideSign(sample: .symbol("tray.and.arrow.down", Palette.group(.sendTo)), meaning: "Purple: a button that sends the text to another app."),
        GuideSign(sample: .capsule("1"), meaning: "A number or letter on the right of a line: press that key to pick the line."),
        GuideSign(sample: .words("= 147", .primary), meaning: "An answer line: a click copies the answer."),
        GuideSign(sample: .symbol("checkmark", GuideColour.green), meaning: "A tick with \"Copied\" in the list: the answer is on the clipboard."),
        GuideSign(sample: .symbol("checkmark.circle", GuideColour.green), meaning: "Green tick in Settings: the Mac allows the app."),
        GuideSign(sample: .symbol("exclamationmark.triangle", GuideColour.amber), meaning: "Orange triangle: the Mac does not allow the app yet."),
        GuideSign(sample: .words("in 4 h", .secondary), meaning: "A small grey line under a time answer: how long until then. It is not copied."),
        GuideSign(sample: .words("Tue 03:00", Palette.group(.sendTo)), meaning: "After \"Calendar ·\": the time the new event gets, in your own time."),
        GuideSign(sample: .symbol("stop.circle", Palette.group(.lookUp)), meaning: "\"Stop reading\": the Mac is reading aloud; a click stops it."),
        GuideSign(sample: .words("· UPS", Palette.group(.lookUp)), meaning: "After \"Track ·\": the carrier found for the parcel number."),
        GuideSign(sample: .symbol("line.3.horizontal", .secondary), meaning: "Three lines (only when the order is unlocked): drag to put the buttons in your order."),
        GuideSign(sample: .words("On / Off", .secondary), meaning: "The switch beside a button: it shows in the list, or not."),
    ]

    /// Newest first. A new version goes at the top.
    static let releases: [Release] = [
        Release(version: "0.4.1", date: "1 January 2027", sections: [
            (heading: "New: search in the list of cities", items: [
                "Settings › General › Time zones: Choose cities… opens the list with search on top, ready to type in. Click a city to tick or untick it, Done to close; then Save as before.",
                "Before: 17 tick boxes in a grid. Now: the button, and under it the chosen cities in one line.",
            ]),
        ]),
        Release(version: "0.4", date: "29 December 2026", sections: [
            ("New", [
                "YouTube (orange, Option + Y): searches YouTube for the marked words in your browser. It shows for words of up to 100 letters.",
                "Images (orange, Option + I): Google's picture search for the marked words. Same limit of 100 letters.",
                "Ask Claude (orange, Option + A): opens a new chat in the Claude app with the marked text already in the question box. Nothing is sent until you add your question and press send. Up to 12 000 letters are handed over. Without the Claude app on the Mac the line says \"Claude app not found\".",
                "Clean link (blue): shows when you mark one web link that carries tracking parts, such as \"?utm_source=…\", \"fbclid\" or YouTube's \"si\". A click puts the clean link in place of the marked one; in text you cannot type in, it is copied.",
                "Collect (blue): adds the marked text on a new line below what is already copied, so you can mark several pieces one after the other and paste them all in one go. It shows when plain text is copied already; a copied file or picture, or a password from a password manager, is left alone. Pressed twice on the same marking, the piece is added once.",
                "Other words (blue, Option + O): mark one word in text you can type in. The list shows up to 5 words with the same meaning; a click, or Control + Option + its number, puts that word in place of yours. English only; when there are none it says \"No other words found\".",
            ]),
            ("Changed", [
                "Search has its own letter: Option + S. Before, it had a number (Control + Option + its place, 3 in the first order).",
                "Sixteen buttons now have a letter key: P, C, T, D, U, L, W, M, R, N, X and the new S, Y, I, A, O. Before: eleven.",
                "The new buttons stand at the end of your order; you can drag them in Settings › Buttons or switch them off there.",
            ]),
            ("Good to know", [
                "Other words asks the free word service Datamuse over the internet and hands it the one marked word, nothing else. Without internet it says \"No other words found\" after at most 4 seconds.",
            ]),
        ]),
        Release(version: "0.3.4", date: "29 December 2026", sections: [
            ("Changed", [
                "The key mark of a line now stands right beside its words (\"Calendar ⌥C\"), so the eye finds it at once. Before, it stood at the far right edge of the list.",
                "The key marks are soft: the keys in the line's colour on a light wash of that colour. Before: white keys on the full colour, which was too loud.",
                "The marks in Settings › Buttons look the same and stand beside the button's name too.",
            ]),
        ]),
        Release(version: "0.3.3", date: "29 December 2026", sections: [
            ("Fixed", [
                "Typing over a marked text no longer sets off a button. Before: with the list showing, a plain C made a calendar event and a plain P sent the text to PARAGON, so replacing a marked word with one that began with C or P (or T, D, U, L, W, M, R, N, X, or a number 1–9) did something you never asked for. Now a plain letter or number is just typing: it replaces the marked text and the list goes away.",
            ]),
            ("Changed", [
                "A line's letter now needs Option held: Option + C for Calendar, Option + P for PARAGON, and so on. Before, the plain key was enough.",
                "A line's number now needs Control and Option held: Control + Option + 3 for the line marked 3. Option alone is not used for numbers, because on a Swedish keyboard Option + a number types @, $, [ and ].",
                "The small mark at the right of each line shows the keys: it reads \"⌥C\" or \"⌃⌥3\" (was \"C\" or \"3\" in a circle). The same marks stand in Settings › Buttons.",
                "The list is 264 points wide (was 244), to make room for the longer marks.",
                "Escape still closes the list, with nothing held. A click on a line works as before.",
            ]),
        ]),
        Release(version: "0.3.2", date: "11 December 2026", sections: [
            ("Changed", [
                "Lexicon stays inside Text Mate. Before: when the exact words had no article (\"pets\"), your browser opened Wikipedia's search page. Now Text Mate asks Wikipedia's search itself and shows the best article in the list (\"pets\" → Pet). When there is really nothing, the line says \"Not in the lexicon\"; the browser never opens.",
                "A click on the entry now opens the whole article in Text Mate's own Lexicon window. Before, it opened the article in your browser.",
                "The grey line under the entry says \"Click opens the article\" (was \"Click opens Wikipedia\").",
                "The lookup now takes at most 10 seconds in all (was up to 8 in two tries, then the browser).",
            ]),
            ("New", [
                "The Lexicon window: the article's picture and title at the top, the short entry at once, then the whole article with its section headings in orange, in thin letters. You can mark and copy any part of it.",
                "Copy puts the whole article on the clipboard. Done (or Escape) closes the window. A small \"Open in browser\" link at the bottom left is there only if you want it.",
                "If the whole article does not come within 6 seconds, the short entry stays and the window says \"Only the short entry could be loaded\".",
            ]),
        ]),
        Release(version: "0.3.1", date: "11 December 2026", sections: [
            ("Changed", [
                "Lexicon: a click on the entry now opens the whole Wikipedia article in your browser. Before, a click copied the entry.",
                "The grey line under the entry now says what a click does: \"Click opens Wikipedia\". Before, it named the article.",
            ]),
            ("New", [
                "Lexicon is much smaller: thin letters at 11 points (was bold at 14), at most 4 lines and about 200 letters (was 8 lines and 320).",
                "Lexicon shows the article's small picture (36 points, rounded corners) left of the entry, when the article has one. The words come first; the picture follows a moment later, or not at all if it takes longer than 4 seconds.",
            ]),
        ]),
        Release(version: "0.3", date: "11 December 2026", sections: [
            ("New", [
                "New button Lexicon (orange, key X): mark a word or a name of up to four words (\"Norrköping\", \"Ada Lovelace\") and press X or click Lexicon. The list shows a short encyclopedia entry from Wikipedia, cut at about 320 letters, with a grey line saying which Wikipedia and which article. A click copies the whole entry.",
                "Swedish text asks Swedish Wikipedia first, everything else English Wikipedia first; when that has no article, the other one is asked.",
                "When there is no single article (nothing found, or a page that lists several meanings), Wikipedia's search page opens in your browser instead.",
                "It asks for at most 8 seconds and never leaves the list hanging. Only the marked words are sent to Wikipedia, nothing else.",
                "Lexicon sits at the end of your button order; drag it higher in Settings › Buttons if you like (unlock the order first).",
            ]),
            ("Differs from Dictionary", [
                "Dictionary (D) gives the meaning of a word from the Mac's own dictionaries; Lexicon (X) tells what a thing, place or person is, from the encyclopedia.",
            ]),
        ]),
        Release(version: "0.2.2", date: "10 December 2026", sections: [
            ("Fixed", [
                "Text Mate now always stays away from AMS Hand Over. Before: after you drew a box or arrow there, Text Mate pressed \u{2318}C to look for marked text and then put the old clipboard back, so the picture without your new mark was pasted. Now a drag in Hand Over is left alone, whatever your Stay away list says.",
            ]),
        ]),
        Release(version: "0.2.1", date: "8 December 2026", sections: [
            ("How it works", [
                "New: How it works starts with a line, \"Course: learn it with a practice screen\", that opens this app's course in the browser: a practice screen where you try every button without touching your own text.",
            ]),
        ]),
        Release(version: "0.2", date: "7 December 2026", sections: [
            ("Time zones", [
                "Calendar in your own time: when the marked time names another place, such as \"December 7, 6 p.m. Pacific\", the purple line now reads \"Calendar · Tue 03:00\". A click starts a new event at that time in your Mac's own time. A from–to time gives \"03:00-04:00\". Before, Calendar got the marked words as they were, so the event landed at 18:00.",
                "Time left: a small grey line under the Time zones answer says how long until then: \"in 4 h 10 min\", \"in 12 days\", \"25 min ago\" or \"now\". It is not copied.",
                "From–to times: \"9 a.m.–5 p.m. ET\", \"9–5 pm ET\", \"09:00-17:00 New York\", \"kl 14.00-15.30\" and \"9:00 am to 5:00 pm\" now work. The answer shows the whole span in each city, for example \"09:00–17:00 New York\" and \"15:00–23:00 Stockholm\". \"9–5 pm\" means 9 in the morning to 5 in the afternoon.",
                "Offsets: \"3 pm UTC+2\", \"15:00 GMT-5\" and \"9:30 UTC+5:30\" now work. The first line repeats what you marked, for example \"15:00 UTC+2\".",
            ]),
            ("New answers (green; a click copies)", [
                "Date: mark a date alone (\"14 March 2027\", \"Dec 7\", \"2026-12-07\") and two lines show \"Sun 14 Mar 2027\" and \"in 97 days · week 10\": the weekday, how far away it is, and the week number.",
                "Add up: mark two or more lines that each hold one number (\"Rent 8 500 kr\", \"Power 640 kr\", \"Phone 299 kr\") and the list shows \"Sum 9 439\", \"Average 3 146.33\" and \"3 numbers\". A click copies the sum.",
                "Percent: \"15% of 240\" shows \"= 36\", \"240 + 25%\" shows \"= 300\" and \"240 - 15%\" shows \"= 204\". The Swedish \"15 % av 240\" works too.",
                "VAT: mark an amount in kronor (\"1 250 kr\", \"1250:-\" or \"SEK 1 250\") and the list shows \"excl. VAT 1 000 kr\" and \"incl. VAT 1 562.5 kr\". It counts 25 % VAT, both ways.",
                "Count: mark five words or more and the list shows \"128 words · 742 letters\".",
            ]),
            ("New buttons", [
                "Tidy up (blue): joins lines that a PDF copy broke, removes double spaces and joins a word that was split with a hyphen at the end of a line. Paragraphs and lists stay as they are. Where you can type, it replaces the text; elsewhere a click copies the tidy text. It is not offered for short lists, and it leaves code, tables and indented text alone. A split word loses its hyphen only when the Mac's spelling check knows the joined word (\"exam-\" + \"ple\" becomes \"example\"); otherwise the hyphen stays (\"well-known\").",
                "Map (orange, key M): a marked street address opens in Apple Maps.",
                "Track parcel (orange): a marked parcel number opens the carrier's tracking page. UPS (1Z…), PostNord (letters, digits, letters such as RR123456785SE, or 18 or 20 digits) and DHL (JJD… or JVGL…) are known. The line names the carrier: \"Track · UPS\".",
                "Read aloud (orange, key R): the Mac reads the marked text, three words or more, with the voice of the text's language. While it reads, the line says \"Stop reading\" for any marked text; a click stops it.",
                "New mail (purple, key N): a marked e-mail address starts a new mail to it in the Mac's standard mail app.",
            ]),
            ("Changed", [
                "Answers in columns (times, sums, VAT) now keep each line on one line and shrink a little instead of wrapping onto a second line.",
                "There are now 26 buttons (before 16). The new ones start at the end of your order, in the second column. Settings › Buttons switches each one on or off.",
                "Letter keys are now P, C, T, D, U, L, W, M, R and N. Before: P, C, T, D, U, L and W.",
                "Count and Read aloud count only words with letters, so a date or a price does not bring them.",
            ]),
            ("Good to know", [
                "Not yet: DHL's link form could not be tried from here, so a DHL parcel may not open the right page.",
                "Not yet: New mail opens the Mac's standard mail app, not AMS Mail Companion, because that app has no link for it yet.",
                "None of the new buttons has been clicked on real marked text by you yet.",
            ]),
        ]),
        Release(version: "0.1.6", date: "7 December 2026", sections: [
            ("New", [
                "Time zones now reads a date in the marking. Understood: \"December 7\", \"Dec 7\", \"December 7, 2026\", \"7 December\", \"7 Dec 2026\", Swedish month names (\"7 december\", \"3 maj\"), \"2026-12-07\", and the words today, tomorrow and tonight (Swedish idag, imorgon, i morgon, ikväll). Before, the day was always today.",
                "A weekday alone also works: \"Tuesday 6 p.m. Pacific\" means the next Tuesday; if today is a Tuesday, it means today. Short forms work too: \"Wed, Dec 9 6 pm PT\", \"Fri 6 pm PT\".",
                "With a date, each line starts with its weekday instead of \"+1d\". Example with Stockholm ticked: \"December 7, 6 p.m. Pacific\" shows \"Mon 18:00 Los Angeles\" and \"Tue 03:00 Stockholm\". A click copies it with the full date: \"Mon 7 Dec 18:00 Los Angeles\", \"Tue 8 Dec 03:00 Stockholm\".",
                "The answer now uses the summer or winter time of that date in both places. Before, it used today's, so a time in a week after a clock change could be one hour off. Example (in 2025): \"20 March 3 pm Eastern\" shows \"Thu 15:00 New York\" and \"Thu 20:00 Stockholm\", 5 hours apart instead of the usual 6, because America is already on summer time and Sweden is not yet.",
                "No year written: the nearest such day. \"December 29\" read in January is last month's; a day more than 90 days back means the coming one.",
                "A marking may now be up to 80 letters long to be read as a time (was 60).",
                "Without a date nothing changes: \"6 p.m. Pacific\" still shows \"18:00 Los Angeles\" and \"03:00 Stockholm +1d\".",
                "Not understood: a date written only with numbers and a slash or dot, such as 7/12 or 12/7, because it can mean two different days.",
            ]),
        ]),
        Release(version: "0.1.5", date: "7 December 2026", sections: [
            ("Fixed", [
                "Marking \"6 p.m. Pacific\" in an email now brings the Time zones line. Before, only short codes (PST, PT, EST) and city names were understood, so a time with a plain zone word got nothing.",
            ]),
            ("New", [
                "Zone words next to a time now work: Pacific (Los Angeles), Eastern (New York), Central (Chicago), Mountain (Denver), Central European (Stockholm), Eastern European (Helsinki), British (London) and Swedish (Stockholm). They count only together with a time; the word \"Pacific\" marked alone brings nothing. City names and short codes still work alone.",
                "A \"Time\", \"Standard Time\", \"Daylight Time\", \"local time\" or Swedish \"tid\" after the place is ignored: \"6 p.m. Pacific Time\", \"3 pm Eastern Standard Time\", \"15:00 svensk tid\".",
                "Small words, weekdays and brackets are ignored: \"at 6 p.m. Pacific\", \"6 p.m. in New York\", \"Tuesday 6 p.m. Pacific\", \"6 pm (PT)\", \"6 p.m. Pacific Time (PT)\".",
                "A time with only a small word works too: \"at 6 pm\", \"klockan 18:00\".",
                "The hint in Settings › General now names \"6 p.m. Pacific\" as an example.",
                "A marking that runs over a line break is read as one piece, for example a time at the end of one line and the place at the start of the next.",
                "A marking may now be up to 60 letters long to be read as a time (was 40).",
                "Example with Stockholm ticked, in winter: \"6 p.m. Pacific\" shows \"18:00 Los Angeles\" and \"03:00 Stockholm +1d\".",
            ]),
        ]),
        Release(version: "0.1.4", date: "4 December 2026", sections: [
            ("New", [
                "A small gear at the bottom right of the list opens Settings, so you no longer need to open the app again to reach them.",
                "Letter keys: P picks PARAGON, C Calendar, T Translate, D Dictionary, U UPPER, L lower. These lines show their letter instead of a number. Search (3), Paste plain (8) and Spelling (9) keep their numbers; the numbers of the six lettered buttons are no longer used.",
                "New button Time zones (key W, green): mark a time such as \"3 pm EST\", \"15:00 New York\" or \"9.30 am PST\" and the list shows it in Stockholm, with the day (+1d / −1d) when it differs. Mark only a city (\"Tokyo\") for the time there now. Settings › General lets you tick more cities.",
                "A \"More\" switch at the foot of the list opens a second column to the right with the lines past the first five; \"Less\" closes it. The second column is open from the start; \"Less\" closes it for that one list.",
                "UPPER and lower now also show in text you cannot type in (a reading view, a web page). There a click copies the changed text and shows \"Copied\", instead of replacing it.",
                "A swap button (two arrows) on the Translate answer translates the other way round, Swedish ↔ English; press again to go back.",
                "Dictionary now shows the word's meaning right in the list (from the Mac's own dictionaries, cut at about 320 letters); a click copies the whole meaning.",
            ]),
            ("Fixed", [
                "PARAGON now takes the text also when it is closed: AMS Text Mate starts PARAGON first and sends the text once it is up. Before, the text only arrived when PARAGON was already running.",
            ]),
            ("Changed", [
                "The order of the buttons can be locked (Settings › Buttons › Lock the order, on from now on). Locked, the drag handles are hidden and your order cannot change by accident; switch the lock off to rearrange, then lock again. The order you have now stays as it is.",
                "The list is a tad larger: 244 points wide (was 204), text 14 point (was 13), lines a little taller.",
                "Translate of one word shows both words, like \"screenshot → skärmdump\"; a click copies only the translation.",
                "Dictionary no longer opens the Mac's Dictionary app, except when the Mac has no meaning for the text.",
            ]),
        ]),
        Release(version: "0.1.3", date: "2 December 2026", sections: [
            ("New", [
                "A line picked with its number key lights up for a moment in its colour, so you see what was picked.",
                "Each button keeps the same number for good, whatever else the list shows. Before, the lines were counted 1, 2, 3 from the top, so a button's number changed with the text.",
                "Settings › Buttons shows each button's number beside it.",
            ]),
            ("Changed", [
                "The first nine switched-on buttons in Settings › Buttons get the numbers 1 to 9; the other six have no number. Drag a button into the top nine to give it a number.",
                "New first order: UPPER 1, lower 2, Search 3, Translate 4, Dictionary 5, PARAGON 6, Calendar 7, Paste plain 8, Spelling 9; then Sort lines, Open link, Reveal in Finder, Calculate, Convert, In kronor (no number).",
                "Spelling suggestions are still counted 1, 2, 3 from the top.",
            ]),
            ("Fixed", [
                "The list now follows your order from Settings › Buttons. Before, dragging changed Settings but the list kept its own order.",
            ]),
        ]),
        Release(version: "0.1.2", date: "2 December 2026", sections: [
            ("New", [
                "Every line in the list has a number on its right, 1 to 9, in the line's colour.",
                "Press that number to pick the line, just like a click. The number is not typed into your text.",
                "This works for spelling suggestions too: press 1 for the first suggestion.",
                "Escape closes the list without doing anything.",
                "The numbers work on the main keys and on a number pad.",
            ]),
            ("Changed", [
                "While the list is showing, the keys 1 to 9 and Escape belong to the list. To type a number over the marked text, close the list first (click elsewhere) or type any other key.",
                "The list is a little wider (204 points, was 184) to make room for the numbers.",
            ]),
        ]),
        Release(version: "0.1.1", date: "2 December 2026", sections: [
            ("Fixed", [
                "Translate did not work on a single word or a short text: the Mac put up its own window asking for the language. Now AMS Text Mate works out the language itself.",
                "A translation that gets no answer stops after 8 seconds and says \"No translation\", instead of waiting for ever.",
            ]),
            ("Changed", [
                "Translate now goes both ways: English text is translated to Swedish, everything else to English. Before, everything went to English.",
                "When the language cannot be told, the line says \"Language not recognised\".",
                "A language whose translation is not on this Mac yet says \"Language not on this Mac\". Download it in System Settings, General, Language & Region, Translation Languages.",
            ]),
            ("New", [
                "Marking text with the keyboard brings the list too: hold Shift, mark with the arrow keys, let go of Shift. Before, only the mouse and the key ⌃ ⌥ T did.",
                "In apps that do not say where the marked text is (Chrome, Notion, Obsidian, Claude, Spark), the list then appears at the mouse pointer.",
            ]),
        ]),
        Release(version: "0.1", date: "2 December 2026", sections: [
            ("The list", [
                "Mark text with the mouse in any app: drag over words, double-click a word, triple-click a line, or click once and Shift-click.",
                "A small list of buttons appears just above the marked text, or below it when there is no room above.",
                "One click on a line acts on the marked text.",
                "The list shows only the buttons that fit the text, so it is never long.",
                "It goes away when you click somewhere else, press any key, scroll or switch to another app.",
                "Press ⌃ ⌥ T to bring the list for the marked text, also when you marked it with the keyboard. If nothing is marked, the Mac beeps.",
                "Hold ⌘ while marking and the list stays away this one time.",
                "It never appears in password fields, and it stays away in the apps on your list (to start with: Jump Desktop, Autodesk Fusion, Final Cut Pro and Motion).",
                "After a click that copies, the line shows a tick and \"Copied\" for a moment.",
            ]),
            ("The 15 buttons", [
                "Blue, edit the text (only where you can type): Paste plain (pastes the clipboard without fonts and colours, only when the clipboard holds text), UPPER, lower, Sort lines (A to Z, needs two lines or more) and Spelling (for one misspelled word: shows suggestions, a click replaces the word).",
                "Orange, look it up: Search (Google, in your browser), Open link (when the text holds a web address, also without https; opens each one), Translate, Dictionary (one word: shows its meaning in the list) and Reveal in Finder (when the text is a file or folder path that exists).",
                "Translate shows the translation right in the list (English to Swedish, everything else to English), and a click on it copies it. It uses the Mac's own translation; the first time, the Mac may ask to download a language.",
                "Green, work it out: Calculate (3*45+12 shows = 147), Convert (12 kg shows 26.5 lb) and In kronor (€79 or 100 USD shows its value in Swedish kronor).",
                "Convert knows kg and lb, g and oz, km and miles, m and ft, cm and inches, °C and °F, litres and US gallons, and km/h and mph.",
                "In kronor uses the rates of the European Central Bank, fetched once a day. Nothing about you is sent.",
                "For all three, the answer stands in the list at once, a click copies it, and your text stays as it is.",
                "Purple, send it to: PARAGON (puts the text into PARAGON's Inbox as one line) and Calendar (opens AMS Calendar Menu on \"New event from text\"; needs AMS Calendar Menu 0.8 or newer).",
            ]),
            ("Settings", [
                "There is no Dock icon and no menu bar icon. Open AMS Text Mate again (for example with Alfred) to get Settings.",
                "Five pages: General, Buttons, Apps, How it works and What's new.",
                "General: switch the list on or off, the key, Open at login, the line about the Mac's permission, the version and Quit.",
                "Buttons: switch each button on or off; the order is locked until you unlock it.",
                "Apps: add or remove apps where the list stays away.",
            ]),
            ("Good to know", [
                "The Mac must allow it once: System Settings › Privacy & Security › Accessibility, then switch on AMS Text Mate. Without that it cannot see marked text.",
                "It cannot work in apps that do not tell the Mac what is marked, for example Kindle, Apple Books, Adobe apps, or another computer's screen in Jump Desktop.",
                "In some apps (Notion, Chrome, Obsidian, Claude, Spark) the Mac does not say where the marked text is. The list then appears at the mouse pointer.",
                "In the page area of Pages, it makes a quick copy to read the text and puts your clipboard back right after.",
                "It keeps a small diary on this Mac: which app, which way of marking, and whether the list appeared. It never keeps the marked text.",
                "Your settings are kept in a file on this Mac.",
                "It is for the Mac only and is installed straight onto the Mac, not through TestFlight.",
                "It runs beside PopClip. Both lists appear until you switch PopClip off.",
                "Built from your picks of 2 December: 15 of your 23 PopClip buttons. Left out by your choice: Copy, Paste, Cut, Drafts, Claude, Craft, Google Translate page and CamelCamelCamel.",
            ]),
        ], closing: "Not yet: press and hold for Paste, a list of websites, folders, and your own buttons."),
    ]
}

// MARK: - Pictures

private func guideImage(_ name: String, dark: Bool) -> NSImage? {
    guard let url = Bundle.main.url(forResource: "\(name)-\(dark ? "night" : "day")", withExtension: "png") else { return nil }
    return NSImage(contentsOf: url)
}

/// A picture of the real screen, rounded, with a hairline border and the numbered circles.
private struct GuidePicture: View {
    let part: GuidePart
    let image: NSImage
    var maxWidth: CGFloat = 560

    var body: some View {
        Image(nsImage: image)
            .resizable().interpolation(.high).scaledToFit()
            .frame(maxWidth: maxWidth)
            .overlay(GeometryReader { box in
                ForEach(part.marks, id: \.number) { mark in
                    Text("\(mark.number)")
                        .font(.caption.bold()).foregroundStyle(.white)
                        .frame(width: 18, height: 18)
                        .background(Circle().fill(part.colour))
                        .position(x: box.size.width * mark.x, y: box.size.height * mark.y)
                }
            })
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.5))
    }
}

private struct BiggerPicture: View {
    let part: GuidePart
    let image: NSImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 10) {
            Label(part.title, systemImage: part.symbol).font(.headline).foregroundStyle(part.colour)
            GuidePicture(part: part, image: image, maxWidth: 820)
            Button { dismiss() } label: { Label("Done", systemImage: "checkmark").frame(minWidth: 84) }
                .buttonStyle(.borderedProminent).tint(part.colour)
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("guideDone")
        }
        .padding(14)
        .onExitCommand { dismiss() }
    }
}

// MARK: - How it works

struct HowItWorksView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var enlarged: GuidePart?

    private func image(for part: GuidePart) -> NSImage? {
        part.picture.flatMap { guideImage($0, dark: scheme == .dark) }
    }

    /// The first part whose picture is really there: it carries the "Click the picture" line.
    private var firstWithPicture: String? {
        GuideData.parts.first { image(for: $0) != nil }?.id
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("How it works", systemImage: "questionmark.circle")
                    .font(.title3.bold()).foregroundStyle(GuideColour.guide)
                Link(destination: URL(string: "https://claude.ai/artifact/EyZTGq9UgHwPJ7XdZYGHb4")!) {
                    Text("Course: learn it with a practice screen").font(.callout.weight(.semibold))
                        .foregroundStyle(GuideColour.guide)
                }
                .accessibilityIdentifier("guide-course")
                ForEach(GuideData.parts) { part in
                    partView(part)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .sheet(item: $enlarged) { part in
            if let picture = image(for: part) { BiggerPicture(part: part, image: picture) }
        }
    }

    @ViewBuilder private func partView(_ part: GuidePart) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(part.title, systemImage: part.symbol).font(.headline).foregroundStyle(part.colour)
            if let picture = image(for: part) {
                Button { enlarged = part } label: { GuidePicture(part: part, image: picture) }
                    .buttonStyle(.plain)
                    .help("Click to see it bigger")
                    .accessibilityIdentifier("guidePicture-\(part.picture ?? "")")
                if part.id == firstWithPicture {
                    Text("Click the picture to see it bigger.").font(.caption).foregroundStyle(.secondary)
                }
            }
            if part.picture == nil && part.lines.isEmpty {
                SignsGrid()
            } else {
                ForEach(part.lines) { line in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        if let n = line.number {
                            Text("\(n)").font(.caption.bold()).foregroundStyle(.white)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(part.colour))
                        }
                        Text(line.text).font(.callout)
                    }
                }
            }
        }
    }
}

/// The signs, drawn for real, in two columns.
private struct SignsGrid: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .topLeading),
                            GridItem(.flexible(), spacing: 14, alignment: .topLeading)],
                  alignment: .leading, spacing: 6) {
            ForEach(GuideData.signs) { sign in
                HStack(alignment: .center, spacing: 8) {
                    sample(sign.sample).frame(width: 64, alignment: .center)
                    Text(sign.meaning).font(.callout).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    @ViewBuilder private func sample(_ sample: GuideSign.Sample) -> some View {
        switch sample {
        case .symbol(let name, let colour):
            Image(systemName: name).font(.title3).foregroundStyle(colour)
        case .words(let text, let colour):
            Text(text).font(.caption).foregroundStyle(colour).lineLimit(1)
        case .capsule(let text):
            Text(text).font(.caption.monospaced())
                .padding(.horizontal, 5).padding(.vertical, 1)
                .background(.quaternary, in: Capsule())
        case .dot(let colour):
            Circle().fill(colour).frame(width: 10, height: 10)
        }
    }
}

// MARK: - What's new

struct WhatsNewView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("What's new", systemImage: "sparkles")
                    .font(.title3.bold()).foregroundStyle(GuideColour.news)
                ForEach(GuideData.releases) { release in
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(release.version) — \(release.date)").font(.headline)
                        ForEach(Array(release.sections.enumerated()), id: \.offset) { _, section in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(section.heading).font(.callout.bold()).foregroundStyle(GuideColour.news)
                                ForEach(Array(section.items.enumerated()), id: \.offset) { _, item in
                                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                                        Text("•").foregroundStyle(.secondary)
                                        Text(item).font(.callout)
                                    }
                                }
                            }
                        }
                        if let closing = release.closing {
                            Text(closing).font(.callout).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
