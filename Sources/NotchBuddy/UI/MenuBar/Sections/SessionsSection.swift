import SwiftUI

struct SessionsSection: View {
    @ObservedObject var sessionStore: SessionStore
    let terminalFocuser: TerminalFocuser

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(
                title: "Sessions",
                icon: "list.bullet",
                trailing: sessionStore.sessions.isEmpty ? "" : "\(sessionStore.sessions.count)"
            )

            if sessionStore.sessions.isEmpty {
                Text("Keine aktiven Sessions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            } else {
                ForEach(sessionStore.sessions.sorted(by: { $0.lastEventAt > $1.lastEventAt })) { session in
                    SessionRow(
                        session: session,
                        focus: { terminalFocuser.focus(session.terminal) },
                        forget: { sessionStore.forget(session.id) }
                    )
                }
            }
        }
    }
}

private struct SessionRow: View {
    let session: Session
    let focus: () -> Void
    let forget: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            statusDot
            VStack(alignment: .leading, spacing: 1) {
                Text(session.terminal?.displayName ?? "Terminal")
                    .font(.system(size: 11, weight: .medium))
                Text(session.displayCwd)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 4)
            Button(action: focus) {
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help("Terminal-Fenster fokussieren")

            Button(action: forget) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help("Aus der Liste entfernen")
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
    }

    private var statusDot: some View {
        Circle()
            .fill(statusColor)
            .frame(width: 7, height: 7)
    }

    private var statusColor: Color {
        switch session.status {
        case .working:        return .blue
        case .needsAttention: return .orange
        case .done:           return .green
        case .idle:           return .secondary
        }
    }
}
