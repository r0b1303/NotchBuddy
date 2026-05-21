import AppKit

/// Geometry of the notch on the MacBook display. We always target the screen
/// whose `safeAreaInsets.top > 0`, ignoring external monitors.
struct NotchScreenInfo: Equatable {
    let screen: NSScreen
    let notchWidth: CGFloat
    let notchHeight: CGFloat

    var hasNotch: Bool { screen.safeAreaInsets.top > 0 }

    static func == (lhs: NotchScreenInfo, rhs: NotchScreenInfo) -> Bool {
        lhs.screen === rhs.screen &&
        lhs.notchWidth == rhs.notchWidth &&
        lhs.notchHeight == rhs.notchHeight
    }

    static func detect() -> NotchScreenInfo {
        let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })
            ?? NSScreen.main
            ?? NSScreen.screens.first!

        let height = max(screen.safeAreaInsets.top, 24)
        let width: CGFloat = {
            if let left = screen.auxiliaryTopLeftArea,
               let right = screen.auxiliaryTopRightArea {
                return screen.frame.width - left.width - right.width
            }
            return 200
        }()
        return NotchScreenInfo(screen: screen, notchWidth: width, notchHeight: height)
    }
}
