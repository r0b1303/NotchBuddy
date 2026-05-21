import AppKit
import SwiftUI

/// Pixel-art mascot drawn entirely in SwiftUI — no external assets, no
/// third-party trademarks. Edit `pattern` to redesign: `1` = filled pixel,
/// `0` = transparent. The grid is automatically centred and scaled to fit
/// whatever frame the view is given.
struct NotchBuddyMascot: View {
    var color: Color = .orange

    /// 8×8 grid. Friendly rounded body, two pinhole eyes, two small feet.
    private static let pattern: [[Int]] = [
        [0, 0, 1, 1, 1, 1, 0, 0],
        [0, 1, 1, 1, 1, 1, 1, 0],
        [1, 1, 1, 1, 1, 1, 1, 1],
        [1, 0, 1, 1, 1, 1, 0, 1],
        [1, 1, 1, 1, 1, 1, 1, 1],
        [1, 1, 1, 1, 1, 1, 1, 1],
        [0, 1, 1, 1, 1, 1, 1, 0],
        [0, 1, 0, 0, 0, 0, 1, 0],
    ]

    var body: some View {
        Canvas { context, size in
            let cols = Self.pattern[0].count
            let rows = Self.pattern.count
            let pixel = floor(min(size.width / CGFloat(cols), size.height / CGFloat(rows)))
            guard pixel > 0 else { return }
            let offsetX = (size.width - pixel * CGFloat(cols)) / 2
            let offsetY = (size.height - pixel * CGFloat(rows)) / 2

            for (r, row) in Self.pattern.enumerated() {
                for (c, cell) in row.enumerated() where cell == 1 {
                    let rect = CGRect(
                        x: offsetX + CGFloat(c) * pixel,
                        y: offsetY + CGFloat(r) * pixel,
                        width: pixel,
                        height: pixel
                    )
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
    }
}

extension NotchBuddyMascot {
    /// Render the mascot as an `NSImage` suitable for use as a menubar icon.
    /// Uses `NSImage`'s deferred drawingHandler so that AppKit treats it as a
    /// proper template image — `button.contentTintColor` then recolors it
    /// per state. `ImageRenderer.nsImage` produced a baked bitmap that didn't
    /// honor the tint.
    static func makeMenuBarImage(side: CGFloat = 18) -> NSImage {
        let img = NSImage(
            size: NSSize(width: side, height: side),
            flipped: false
        ) { rect in
            let cols = pattern[0].count
            let rows = pattern.count
            let pixel = floor(min(rect.width / CGFloat(cols), rect.height / CGFloat(rows)))
            guard pixel > 0 else { return true }
            let offsetX = (rect.width - pixel * CGFloat(cols)) / 2
            let offsetY = (rect.height - pixel * CGFloat(rows)) / 2

            NSColor.black.setFill()
            for (r, row) in pattern.enumerated() {
                for (c, cell) in row.enumerated() where cell == 1 {
                    // AppKit's y-origin is at the bottom; flip the row index.
                    let cellY = rect.height - offsetY - CGFloat(r + 1) * pixel
                    let cellRect = NSRect(
                        x: offsetX + CGFloat(c) * pixel,
                        y: cellY,
                        width: pixel,
                        height: pixel
                    )
                    cellRect.fill()
                }
            }
            return true
        }
        img.isTemplate = true
        return img
    }
}
