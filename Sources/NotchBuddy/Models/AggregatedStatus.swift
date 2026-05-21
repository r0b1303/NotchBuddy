import Foundation

/// What the notch should show, derived from the union of all live sessions.
/// Priority: needsAttention > working > done > idle.
struct AggregatedStatus: Equatable {
    enum Primary: Equatable {
        case idle
        case working
        case needsAttention
        case done
    }

    let primary: Primary
    let needsAttentionCount: Int
    let workingCount: Int
    let doneCount: Int
    /// Number of sessions that are currently contributing to the visible state.
    let totalActive: Int

    static let idle = AggregatedStatus(
        primary: .idle,
        needsAttentionCount: 0,
        workingCount: 0,
        doneCount: 0,
        totalActive: 0
    )
}
