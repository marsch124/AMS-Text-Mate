import SwiftUI
import AppKit
import TextMateCore

/// The colours of the app, each pleasing by day and by night. Never teal or cyan.
enum Palette {
    private static func dynamic(day: (CGFloat, CGFloat, CGFloat), night: (CGFloat, CGFloat, CGFloat)) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let c = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? night : day
            return NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }

    private static func grey(day: CGFloat, night: CGFloat) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            NSColor(srgbRed: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? night : day,
                    green: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? night : day,
                    blue: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? night : day, alpha: 1)
        })
    }

    /// How strong the wash behind a line's key mark is: its group colour at this share (0.3.4; before a full fill).
    static let keyWash: Double = 0.15

    /// The colour of a button group: edit blue, look up orange, work out green, send to purple.
    static func group(_ g: ButtonGroup) -> Color {
        switch g {
        case .edit: return dynamic(day: (0.0, 0.42, 0.95), night: (0.30, 0.64, 1.0))
        case .lookUp: return dynamic(day: (0.85, 0.42, 0.0), night: (1.0, 0.62, 0.10))
        case .workOut: return dynamic(day: (0.10, 0.58, 0.20), night: (0.25, 0.82, 0.38))
        case .sendTo: return dynamic(day: (0.55, 0.25, 0.85), night: (0.78, 0.50, 1.0))
        }
    }

    /// The plate behind the list and its edge.
    static let plate = grey(day: 1.0, night: 0.18)
    static let edge = grey(day: 0.80, night: 0.34)

    /// The heading colour of each Settings page.
    static let general = dynamic(day: (0.0, 0.42, 0.95), night: (0.30, 0.64, 1.0))
    static let buttons = dynamic(day: (0.55, 0.25, 0.85), night: (0.78, 0.50, 1.0))
    static let apps = dynamic(day: (0.85, 0.42, 0.0), night: (1.0, 0.62, 0.10))
    static let guide = dynamic(day: (0.10, 0.58, 0.20), night: (0.25, 0.82, 0.38))
    static let news = dynamic(day: (0.84, 0.23, 0.45), night: (1.0, 0.55, 0.71))
}
