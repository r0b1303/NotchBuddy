import Combine
import Foundation

/// All live Claude Code sessions and the derived aggregated state for the notch.
///
/// Lifecycle of a session:
///   `apply(event:)` upserts, sets status & timestamps.
///   When status becomes `.done`, `doneAt` is recorded.
///   `fadeOutDoneSessions()` flips lingering `.done` to `.idle` so the pill clears.
///   Every 30 s the cleanup timer removes sessions whose `doneAt` exceeds the TTL.
@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [Session] = []
    @Published private(set) var aggregated: AggregatedStatus = .idle

    private let settingsStore: SettingsStore
    private var cleanupTimer: Timer?
    private var cancellables: Set<AnyCancellable> = []

    init(settingsStore: SettingsStore) {
        self.settingsStore = settingsStore

        // Settings change → recompute aggregate (toggles may hide some states).
        settingsStore.$settings
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.recompute()
            }
            .store(in: &cancellables)

        startCleanupTimer()
    }

    deinit {
        cleanupTimer?.invalidate()
    }

    /// Upsert a session from a hook event.
    func apply(event: HookEvent) {
        Logger.info("event: session=\(event.sessionId) status=\(event.status.rawValue) cwd=\(event.cwd ?? "-") tty=\(event.terminal?.tty ?? "-")")
        let now = Date()
        if let idx = sessions.firstIndex(where: { $0.id == event.sessionId }) {
            sessions[idx].status = event.status
            if let cwd = event.cwd { sessions[idx].cwd = cwd }
            if let terminal = event.terminal { sessions[idx].terminal = terminal }
            sessions[idx].lastEventAt = now
            sessions[idx].doneAt = event.status == .done ? now : nil
        } else {
            sessions.append(Session(
                id: event.sessionId,
                status: event.status,
                cwd: event.cwd,
                terminal: event.terminal,
                lastEventAt: now,
                doneAt: event.status == .done ? now : nil
            ))
        }
        recompute()
    }

    func forget(_ sessionId: String) {
        sessions.removeAll { $0.id == sessionId }
        recompute()
    }

    /// Forces a recompute (used after time-driven changes like done-fade).
    func refresh() {
        recompute()
    }

    /// Drop sessions currently in `.done`. Called by NotchController once the
    /// done-fade timer fires — at that point the pill is already cleared, so
    /// keeping the session around would only inflate counters on the next event.
    func fadeOutDoneSessions() {
        let before = sessions.count
        sessions.removeAll { $0.status == .done }
        if sessions.count != before {
            recompute()
        }
    }

    private func recompute() {
        let settings = settingsStore.settings
        let visible = sessions.filter { session in
            switch session.status {
            case .working:        return settings.showWorking
            case .needsAttention: return settings.showNeedsAttention
            case .done:           return settings.showDone
            case .idle:           return false
            }
        }

        let needs = visible.filter { $0.status == .needsAttention }.count
        let working = visible.filter { $0.status == .working }.count
        let done = visible.filter { $0.status == .done }.count
        let total = visible.count

        let primary: AggregatedStatus.Primary = {
            if needs > 0    { return .needsAttention }
            if working > 0  { return .working }
            if done > 0     { return .done }
            return .idle
        }()

        aggregated = AggregatedStatus(
            primary: primary,
            needsAttentionCount: needs,
            workingCount: working,
            doneCount: done,
            totalActive: total
        )
    }

    private func startCleanupTimer() {
        cleanupTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.cleanup()
            }
        }
    }

    private func cleanup() {
        let doneTtl = settingsStore.settings.doneSessionTtlMinutes * 60
        let staleTtl: TimeInterval = 60 * 60   // 60 min without any event → stale, drop
        let now = Date()
        let before = sessions.count
        sessions.removeAll { session in
            // Done sessions: drop after the configured done-TTL.
            if let doneAt = session.doneAt {
                return now.timeIntervalSince(doneAt) > doneTtl
            }
            // Otherwise: drop if no event arrived for a long time (orphaned terminal).
            return now.timeIntervalSince(session.lastEventAt) > staleTtl
        }
        if sessions.count != before {
            recompute()
        }
    }
}
