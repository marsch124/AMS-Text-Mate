import CoreGraphics

/// Where the list goes on the screen. Coordinates count from the bottom-left (as the Mac's windows do).
public enum BarPlace {
    public static let gap: CGFloat = 6

    /// Above the marked text, centred on it; below it when there is no room above; always inside the screen.
    public static func origin(size: CGSize, anchor: CGRect, screen: CGRect) -> (origin: CGPoint, above: Bool) {
        var x = anchor.midX - size.width / 2
        var y = anchor.maxY + gap
        var above = true
        if y + size.height > screen.maxY - 4 {
            y = anchor.minY - gap - size.height
            above = false
        }
        x = min(max(x, screen.minX + 6), screen.maxX - size.width - 6)
        y = min(max(y, screen.minY + 6), screen.maxY - size.height - 4)
        return (CGPoint(x: x, y: y), above)
    }

    /// The place of the marked text when the app does not tell it: around where the mouse went down and came up.
    public static func pointerAnchor(down: CGPoint, up: CGPoint) -> CGRect {
        CGRect(x: min(down.x, up.x), y: min(down.y, up.y) - 9, width: max(abs(down.x - up.x), 1), height: abs(down.y - up.y) + 18)
    }

    /// A rectangle the app reported is only believed when the mouse came up near it.
    public static func believable(_ rect: CGRect, up: CGPoint) -> Bool {
        rect.insetBy(dx: -90, dy: -90).contains(up)
    }
}
