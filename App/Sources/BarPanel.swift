import AppKit
import SwiftUI

/// One row of the list. In the proof the rows do nothing yet.
struct BarRow: Identifiable {
    let id: String
    let symbol: String
    let word: String
    let group: Int   // 0 edit · 1 look up · 2 work out · 3 send to
}

enum BarColors {
    /// Each group of buttons has its own colour, by day and by night.
    static func group(_ g: Int) -> Color {
        func dyn(_ day: NSColor, _ night: NSColor) -> Color {
            Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? night : day })
        }
        switch g {
        case 0: return dyn(NSColor(srgbRed: 0.0, green: 0.42, blue: 0.95, alpha: 1), NSColor(srgbRed: 0.30, green: 0.64, blue: 1.0, alpha: 1))
        case 1: return dyn(NSColor(srgbRed: 0.85, green: 0.42, blue: 0.0, alpha: 1), NSColor(srgbRed: 1.0, green: 0.62, blue: 0.10, alpha: 1))
        case 2: return dyn(NSColor(srgbRed: 0.10, green: 0.58, blue: 0.20, alpha: 1), NSColor(srgbRed: 0.25, green: 0.82, blue: 0.38, alpha: 1))
        default: return dyn(NSColor(srgbRed: 0.55, green: 0.25, blue: 0.85, alpha: 1), NSColor(srgbRed: 0.78, green: 0.50, blue: 1.0, alpha: 1))
        }
    }
    static let plate = Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(white: 0.18, alpha: 1) : .white })
    static let edge = Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(white: 0.34, alpha: 1) : NSColor(white: 0.80, alpha: 1) })
}

struct BarList: View {
    let note: String?
    let rows: [BarRow]
    let tap: (BarRow) -> Void
    @State private var over: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let note {
                Text(note).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                    .padding(.horizontal, 10).padding(.bottom, 3)
            }
            ForEach(rows) { row in
                HStack(spacing: 8) {
                    Image(systemName: row.symbol).font(.system(size: 13, weight: .medium))
                        .foregroundStyle(BarColors.group(row.group)).frame(width: 20)
                    Text(row.word).font(.system(size: 13)).foregroundStyle(.primary)
                    Spacer(minLength: 0)
                }
                .frame(height: 24).padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: 5).fill(BarColors.group(row.group).opacity(over == row.id ? 0.16 : 0)).padding(.horizontal, 4))
                .contentShape(Rectangle())
                .onHover { over = $0 ? row.id : (over == row.id ? nil : over) }
                .onTapGesture { tap(row) }
                .accessibilityIdentifier("bar.\(row.id)")
            }
        }
        .frame(width: 168).padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 10).fill(BarColors.plate))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(BarColors.edge, lineWidth: 0.5))
        .padding(1)
    }
}

/// A view that takes the very first click, though its window never becomes the active one.
final class FirstClickHost<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// The small list at the marked text. It never takes the keyboard and never makes this app the active one,
/// so the marked text stays marked in the app in front.
final class BarPanel: NSPanel {
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 170, height: 100),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        hidesOnDeactivate = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovable = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Where the list goes: above the marked text, centred on it; below when there is no room above.
    static func origin(size: NSSize, anchor: CGRect, screen: CGRect) -> NSPoint {
        var x = anchor.midX - size.width / 2
        var y = anchor.maxY + 6
        if y + size.height > screen.maxY - 4 { y = anchor.minY - 6 - size.height }
        x = min(max(x, screen.minX + 6), screen.maxX - size.width - 6)
        y = min(max(y, screen.minY + 6), screen.maxY - size.height - 4)
        return NSPoint(x: x, y: y)
    }

    func show(rows: [BarRow], note: String?, anchor: CGRect, appearance: NSAppearance? = nil, tap: @escaping (BarRow) -> Void) {
        let host = FirstClickHost(rootView: BarList(note: note, rows: rows, tap: tap))
        self.appearance = appearance
        contentView = host
        let size = host.fittingSize
        let mid = NSPoint(x: anchor.midX, y: anchor.midY)
        let screen = (NSScreen.screens.first { $0.frame.contains(mid) } ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
        setFrame(NSRect(origin: Self.origin(size: size, anchor: anchor, screen: screen), size: size), display: true)
        invalidateShadow()
        orderFrontRegardless()
    }

    func hide() { if isVisible { orderOut(nil) } }
}
