import SwiftUI

/// Root SwiftUI view shown inside the menu-bar popover.
struct SettingsView: View {
    @ObservedObject var settingsStore: SettingsStore
    @ObservedObject var sessionStore: SessionStore
    let soundPlayer: SoundPlayer
    let terminalFocuser: TerminalFocuser
    @ObservedObject var testSequenceRunner: TestSequenceRunner

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                SoundSection(settingsStore: settingsStore, soundPlayer: soundPlayer)
                Divider()
                BehaviorSection(settingsStore: settingsStore)
                Divider()
                HooksSection(settingsStore: settingsStore)
                Divider()
                SessionsSection(sessionStore: sessionStore, terminalFocuser: terminalFocuser)
                Divider()
                AboutSection(testSequenceRunner: testSequenceRunner)
            }
            .padding(16)
        }
        .frame(width: 360)
        .frame(minHeight: 200, maxHeight: 580)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "rectangle.dashed")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
            Text("NotchBuddy")
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            statusPill
        }
    }

    @ViewBuilder
    private var statusPill: some View {
        let agg = sessionStore.aggregated
        let (label, color): (String, Color) = {
            switch agg.primary {
            case .idle:
                return ("Idle", .secondary)
            case .working:
                let suffix = agg.workingCount > 1 ? " (\(agg.workingCount))" : ""
                return ("Arbeitet" + suffix, .blue)
            case .needsAttention:
                let suffix = agg.totalActive > 1 ? " (\(agg.needsAttentionCount)/\(agg.totalActive))" : ""
                return ("Braucht dich" + suffix, .orange)
            case .done:
                return ("Fertig", .green)
            }
        }()
        Text(label)
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule(style: .continuous))
    }
}
