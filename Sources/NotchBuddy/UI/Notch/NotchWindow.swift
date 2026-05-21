import AppKit
import SwiftUI

/// Non-activating panel pinned to the MacBook's notch screen.
/// Top edge is flush with the screen, bottom corners are rounded so the pill
/// looks like the notch extending downward / outward. SwiftUI inside reacts
/// to `NotchController`'s @Published state via @ObservedObject.
@MainActor
final class NotchWindow {
    private let panel: NotchPanel
    private let hostingView: NSHostingView<NotchRootView>
    private weak var controller: NotchController?

    init(controller: NotchController) {
        self.controller = controller
        let info = controller.screenInfo

        let rootView = NotchRootView(controller: controller, notchWidth: info.notchWidth)
        let hosting = NSHostingView(rootView: rootView)
        self.hostingView = hosting

        let panel = NotchPanel(
            contentRect: Self.targetFrame(for: .idle, info: info),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.popUpMenuWindow)))
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.contentView = hosting
        panel.alphaValue = 0
        panel.ignoresMouseEvents = true
        panel.orderFrontRegardless()

        self.panel = panel
    }

    func update(aggregated: AggregatedStatus, notchEnabled: Bool) {
        guard let controller else { return }
        let info = controller.screenInfo
        let primary: AggregatedStatus.Primary = notchEnabled ? aggregated.primary : .idle
        let frame = Self.targetFrame(for: aggregated, primary: primary, info: info)
        let alpha: CGFloat = primary == .idle ? 0 : 1
        panel.ignoresMouseEvents = primary == .idle

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.36
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
            ctx.allowsImplicitAnimation = true
            panel.animator().setFrame(frame, display: true)
            panel.animator().alphaValue = alpha
        }
    }

    /// Move the window onto the (possibly new) notch screen after a display change.
    func relocate() {
        guard let controller else { return }
        let info = controller.screenInfo
        hostingView.rootView = NotchRootView(controller: controller, notchWidth: info.notchWidth)
        let frame = Self.targetFrame(for: controller.aggregated, primary: controller.aggregated.primary, info: info)
        panel.setFrame(frame, display: true)
    }

    // MARK: - Geometry

    /// Convenience for the "no sessions yet" initial state.
    private static func targetFrame(for primary: AggregatedStatus.Primary, info: NotchScreenInfo) -> NSRect {
        targetFrame(for: .idle, primary: primary, info: info)
    }

    private static func targetFrame(for aggregated: AggregatedStatus,
                                    primary: AggregatedStatus.Primary,
                                    info: NotchScreenInfo) -> NSRect {
        let nh = info.notchHeight
        let nw = info.notchWidth
        let extraWidth: CGFloat
        switch primary {
        case .idle:
            extraWidth = 0
        case .working:
            // logo + mascot + optional " (N)"
            extraWidth = 105 + (aggregated.workingCount > 1 ? 26 : 0)
        case .needsAttention:
            // logo + mascot + optional " (k/N)" + arrow
            extraWidth = 125 + (aggregated.totalActive > 1 ? 38 : 0)
        case .done:
            // logo + mascot + check + optional " (N)"
            extraWidth = 125 + (aggregated.doneCount > 1 ? 26 : 0)
        }
        let width = nw + extraWidth
        return NSRect(
            x: (info.screen.frame.midX - width / 2).rounded(),
            y: info.screen.frame.maxY - nh,
            width: width,
            height: nh
        )
    }
}

final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
