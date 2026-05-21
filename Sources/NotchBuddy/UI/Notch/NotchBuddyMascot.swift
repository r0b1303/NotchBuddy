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
    /// The returned image has its alpha set by the pattern; combine with
    /// `nsImage.isTemplate = true` and `button.contentTintColor = …` to recolor
    /// per state.
    @MainActor
    static func makeMenuBarImage(side: CGFloat = 18) -> NSImage? {
        let view = NotchBuddyMascot(color: .black)
            .frame(width: side, height: side)
        let renderer = ImageRenderer(content: view)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2.0
        return renderer.nsImage
    }
}
