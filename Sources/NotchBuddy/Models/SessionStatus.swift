import Foundation

/// One Claude Code session's current state.
enum SessionStatus: String, Codable, Equatable, CaseIterable {
    case working
    case needsAttention = "needs-attention"
    case done
    case idle
}
