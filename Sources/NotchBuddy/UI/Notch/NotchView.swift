import SwiftUI

/// A black pill flush with the screen top. Top edge flat, bottom corners rounded
/// — visually merges with the notch. The Claude logo sits in the left flank as
/// the universal brand+status indicator (rotating for working, pulsing orange
/// for needs-attention, tinted green for done); the right flank carries the
/// status text with an optional `(N)` counter for multi-session aggregates.
struct NotchRootView: View {
    @ObservedObject var controller: NotchController
    let notchWidth: CGFloat

    private static let bottomRadius: CGFloat = 14
    private static let logoSize: CGFloat = 13

    private var shape: some Shape {
        UnevenRoundedRectangle(
            topLeadingRadius: 0,
            bottomLeadingRadius: Self.bottomRadius,
            bottomTrailingRadius: Self.bottomRadius,
            topTrailingRadius: 0,
            style: .continuous
        )
    }

    var body: some View {
        ZStack {
            shape
                .fill(Color.black)

            HStack(spacing: 0) {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    leftIndicator
                        .padding(.trailing, 8)
                }
                .frame(maxWidth: .infinity)

                Color.clear.frame(width: notchWidth)

                HStack(spacing: 0) {
                    rightText
                        .padding(.leading, 8)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(shape)
        .onTapGesture {
            controller.handleTap()
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: controller.aggregated)
    }

    @ViewBuilder
    private var leftIndicator: some View {
        switch controller.aggregated.primary {
        case .working:
            SpinningClaudeLogo()
                .frame(width: Self.logoSize, height: Self.logoSize)
        case .needsAttention:
            PulsingClaudeLogo(color: .orange)
                .frame(width: Self.logoSize, height: Self.logoSize)
        case .done:
            ClaudeLogo(color: .green)
                .frame(width: Self.logoSize, height: Self.logoSize)
        case .idle:
            EmptyView()
        }
    }

    @ViewBuilder
    private var rightText: some View {
        let agg = controller.aggregated
        switch agg.primary {
        case .working:
            HStack(spacing: 5) {
                claudeCodeMascot
                if agg.workingCount > 1 {
                    counter("(\(agg.workingCount))")
                }
            }
            .lineLimit(1)
        case .needsAttention:
            HStack(spacing: 5) {
                claudeCodeMascot
                if agg.totalActive > 1 {
                    counter("(\(agg.needsAttentionCount)/\(agg.totalActive))")
                }
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.orange)
            }
            .lineLimit(1)
        case .done:
            HStack(spacing: 5) {
                claudeCodeMascot
                if agg.doneCount > 1 {
                    counter("(\(agg.doneCount))")
                }
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.green)
            }
            .lineLimit(1)
        case .idle:
            EmptyView()
        }
    }

    /// The NotchBuddy pixel-art mascot, drawn entirely in SwiftUI (no bundled
    /// assets). See `NotchBuddyMascot` for the pattern definition.
    private var claudeCodeMascot: some View {
        NotchBuddyMascot()
            .frame(width: 20, height: 20)
            .accessibilityLabel("NotchBuddy")
    }

    private func counter(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .regular, design: .rounded))
            .foregroundStyle(.white.opacity(0.55))
            .monospacedDigit()
    }
}
