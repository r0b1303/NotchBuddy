import Foundation

/// Parsed payload from a single hook invocation, ready for `SessionStore.apply`.
struct HookEvent {
    let status: SessionStatus
    let sessionId: String
    let cwd: String?
    let terminal: TerminalLocator?
}
