import Foundation

/// Drives a synthetic session through all visible states so the user can see the
/// notch UI without setting up real Claude Code sessions. The synthetic session
/// uses a reserved id and is forgotten when the run finishes (or is cancelled),
/// so real sessions are never affected.
@MainActor
final class TestSequenceRunner: ObservableObject {
    @Published private(set) var isRunning = false

    private let sessionStore: SessionStore
    private var task: Task<Void, Never>?

    private static let testSessionId = "__notchbuddy_test__"

    init(sessionStore: SessionStore) {
        self.sessionStore = sessionStore
    }

    func run() {
        guard !isRunning else { return }
        isRunning = true
        task = Task { [weak self] in
            await self?.execute()
            await MainActor.run {
                self?.task = nil
                self?.isRunning = false
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        sessionStore.forget(Self.testSessionId)
        isRunning = false
    }

    private func execute() async {
        let event: (SessionStatus) -> HookEvent = { status in
            HookEvent(
                status: status,
                sessionId: Self.testSessionId,
                cwd: NSHomeDirectory() + "/Demo",
                terminal: nil
            )
        }

        await step(event: event(.working), pauseSeconds: 3.0)
        guard !Task.isCancelled else { cleanup(); return }

        await step(event: event(.needsAttention), pauseSeconds: 3.5)
        guard !Task.isCancelled else { cleanup(); return }

        await step(event: event(.done), pauseSeconds: 5.0)
        cleanup()
    }

    private func step(event: HookEvent, pauseSeconds: Double) async {
        sessionStore.apply(event: event)
        try? await Task.sleep(nanoseconds: UInt64(pauseSeconds * 1_000_000_000))
    }

    private func cleanup() {
        sessionStore.forget(Self.testSessionId)
    }
}
