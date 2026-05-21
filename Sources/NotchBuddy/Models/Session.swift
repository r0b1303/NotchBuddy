import Foundation

/// A single Claude Code session tracked by NotchBuddy. One terminal window/tab
/// typically maps to one session (Claude Code assigns the session_id, we just
/// associate the terminal locator from the hook env).
struct Session: Identifiable, Equatable {
    /// Stable session UUID from Claude Code's hook JSON.
    let id: String
    var status: SessionStatus
    var cwd: String?
    var terminal: TerminalLocator?

    /// Last time we received any event for this session.
    var lastEventAt: Date
    /// When the session most recently entered `.done`. Cleared on any non-done event.
    /// Used by the TTL cleanup to forget done sessions after a configured time.
    var doneAt: Date?

    /// Human-readable cwd (tilde-expanded). "—" when unknown.
    var displayCwd: String {
        guard let cwd, !cwd.isEmpty else { return "—" }
        let home = NSHomeDirectory()
        if cwd.hasPrefix(home) {
            return "~" + cwd.dropFirst(home.count)
        }
        return cwd
    }
}
